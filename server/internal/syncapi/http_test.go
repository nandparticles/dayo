package syncapi

import (
	"bytes"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"strings"
	"sync"
	"testing"
	"time"
)

func testHandler(t *testing.T) (*Store, http.Handler) {
	t.Helper()
	store, err := OpenStore(filepath.Join(t.TempDir(), "database with spaces", "sync.db"))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() {
		if err := store.Close(); err != nil {
			t.Errorf("close test database: %v", err)
		}
	})
	return store, NewHandler(store)
}

func TestPushPullAndConflictResolution(t *testing.T) {
	_, handler := testHandler(t)
	baseTime := time.Date(2026, 12, 9, 0, 0, 0, 0, time.UTC)

	first := Change{
		Entity: EntityHistory, ID: "41", UpdatedAt: baseTime, DeviceID: "device-a",
		Data: json.RawMessage(`{"id":41,"chapterId":9,"readAt":null,"readDuration":30}`),
	}
	response := push(t, handler, []Change{first})
	if response.Code != http.StatusOK {
		t.Fatalf("first push status = %d, body = %s", response.Code, response.Body)
	}
	var firstResult PushResponse
	decodeResponse(t, response, &firstResult)
	if firstResult.Applied != 1 || firstResult.Cursor != 1 {
		t.Fatalf("first push result = %+v, want applied=1 cursor=1", firstResult)
	}

	stale := first
	stale.UpdatedAt = baseTime.Add(-time.Minute)
	stale.DeviceID = "device-z"
	stale.Data = json.RawMessage(`{"readDuration":10}`)
	response = push(t, handler, []Change{stale})
	var staleResult PushResponse
	decodeResponse(t, response, &staleResult)
	if staleResult.Applied != 0 || staleResult.Cursor != 1 {
		t.Fatalf("stale push result = %+v, want applied=0 cursor=1", staleResult)
	}

	tie := first
	tie.DeviceID = "device-z"
	tie.Data = json.RawMessage(`{"id":41,"chapterId":9,"readAt":null,"readDuration":75}`)
	response = push(t, handler, []Change{tie})
	var tieResult PushResponse
	decodeResponse(t, response, &tieResult)
	if tieResult.Applied != 1 || tieResult.Cursor != 2 {
		t.Fatalf("tie push result = %+v, want applied=1 cursor=2", tieResult)
	}

	response = httptest.NewRecorder()
	handler.ServeHTTP(response, httptest.NewRequest(http.MethodGet, "/v1/sync/pull?cursor=0", nil))
	var pullResult PullResponse
	decodeResponse(t, response, &pullResult)
	if response.Code != http.StatusOK {
		t.Fatalf("pull status = %d, body = %s", response.Code, response.Body)
	}
	if len(pullResult.Records) != 1 || pullResult.Cursor != 2 {
		t.Fatalf("pull result = %+v, want one latest record at cursor 2", pullResult)
	}
	record := pullResult.Records[0]
	if record.DeviceID != "device-z" || record.Revision != 2 ||
		!bytes.Contains(record.Data, []byte(`"readDuration":75`)) {
		t.Fatalf("pulled winning record = %+v", record)
	}
}

func TestPullUsesRevisionCursorAndPagination(t *testing.T) {
	_, handler := testHandler(t)
	now := time.Now().UTC()
	changes := []Change{
		{Entity: EntityLibrary, ID: "manga-1", UpdatedAt: now, DeviceID: "d1", Data: json.RawMessage(`{"favorite":true}`)},
		{Entity: EntitySettings, ID: "reader", UpdatedAt: now, DeviceID: "d1", Data: json.RawMessage(`{"mode":"vertical"}`)},
	}
	response := push(t, handler, changes)
	if response.Code != http.StatusOK {
		t.Fatalf("push status = %d, body = %s", response.Code, response.Body)
	}

	response = httptest.NewRecorder()
	handler.ServeHTTP(response, httptest.NewRequest(http.MethodGet, "/v1/sync/pull?limit=1", nil))
	var firstPage PullResponse
	decodeResponse(t, response, &firstPage)
	if len(firstPage.Records) != 1 || !firstPage.HasMore || firstPage.Cursor != 1 {
		t.Fatalf("first pull page = %+v", firstPage)
	}

	response = httptest.NewRecorder()
	handler.ServeHTTP(response, httptest.NewRequest(
		http.MethodGet,
		fmt.Sprintf("/v1/sync/pull?cursor=%d&limit=1", firstPage.Cursor),
		nil,
	))
	var secondPage PullResponse
	decodeResponse(t, response, &secondPage)
	if len(secondPage.Records) != 1 || secondPage.HasMore || secondPage.Cursor != 2 {
		t.Fatalf("second pull page = %+v", secondPage)
	}
}

func TestDeletionWinsSameTimestampAndDevice(t *testing.T) {
	store, handler := testHandler(t)
	now := time.Now().UTC()
	change := Change{
		Entity: EntityLibrary, ID: "manga-1", UpdatedAt: now, DeviceID: "device-a",
		Data: json.RawMessage(`{"favorite":true}`),
	}
	response := push(t, handler, []Change{change})
	if response.Code != http.StatusOK {
		t.Fatalf("snapshot push status = %d, body = %s", response.Code, response.Body)
	}

	change.Deleted = true
	change.Data = nil
	response = push(t, handler, []Change{change})
	if response.Code != http.StatusOK {
		t.Fatalf("deletion push status = %d, body = %s", response.Code, response.Body)
	}

	result, err := store.Pull(t.Context(), 0, 10)
	if err != nil {
		t.Fatal(err)
	}
	if len(result.Records) != 1 || !result.Records[0].Deleted {
		t.Fatalf("pulled record = %+v, want deletion tombstone", result.Records)
	}
}

func TestPushRejectsInvalidAndUnknownPayloads(t *testing.T) {
	_, handler := testHandler(t)
	validEnvelope := `{"entity":"history","id":"41","updatedAt":"2026-12-09T00:00:00Z","deviceId":"device-a","data":`
	tests := []struct {
		name string
		body string
	}{
		{name: "non-object payload", body: validEnvelope + `[]}`},
		{name: "unknown entity", body: `{"changes":[{"entity":"track","id":"1","updatedAt":"2026-12-09T00:00:00Z","deviceId":"d1","data":{}}]}`},
		{name: "unknown envelope field", body: `{"changes":[],"unexpected":true}`},
		{name: "trailing JSON", body: `{"changes":[]} {}`},
		{name: "missing data", body: `{"changes":[{"entity":"history","id":"41","updatedAt":"2026-12-09T00:00:00Z","deviceId":"d1"}]}`},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			request := httptest.NewRequest(http.MethodPost, "/v1/sync/push", strings.NewReader(test.body))
			response := httptest.NewRecorder()
			handler.ServeHTTP(response, request)
			if response.Code != http.StatusBadRequest {
				t.Fatalf("status = %d, want 400; body = %s", response.Code, response.Body)
			}
		})
	}
}

func TestPushValidationDoesNotPartiallyApplyBatch(t *testing.T) {
	store, handler := testHandler(t)
	valid := Change{
		Entity: EntityHistory, ID: "41", UpdatedAt: time.Now().UTC(),
		DeviceID: "device-a", Data: json.RawMessage(`{"chapterId":9}`),
	}
	invalid := valid
	invalid.ID = "42"
	invalid.Entity = "unsupported"
	response := push(t, handler, []Change{valid, invalid})
	if response.Code != http.StatusBadRequest {
		t.Fatalf("status = %d, want 400; body = %s", response.Code, response.Body)
	}
	result, err := store.Pull(t.Context(), 0, 10)
	if err != nil {
		t.Fatal(err)
	}
	if len(result.Records) != 0 || result.Cursor != 0 {
		t.Fatalf("invalid batch persisted records: %+v", result)
	}
}

func TestConcurrentPushesKeepLatestTimestamp(t *testing.T) {
	store, _ := testHandler(t)
	baseTime := time.Date(2026, 12, 9, 0, 0, 0, 0, time.UTC)
	const writes = 24
	var wait sync.WaitGroup
	errors := make(chan error, writes)
	for i := 0; i < writes; i++ {
		wait.Add(1)
		go func(index int) {
			defer wait.Done()
			change := Change{
				Entity: EntityHistory, ID: "41",
				UpdatedAt: baseTime.Add(time.Duration(index) * time.Second),
				DeviceID:  fmt.Sprintf("device-%02d", index),
				Data:      json.RawMessage(fmt.Sprintf(`{"readDuration":%d}`, index)),
			}
			_, _, err := store.Apply(t.Context(), []Change{change})
			if err != nil {
				errors <- err
			}
		}(i)
	}
	wait.Wait()
	close(errors)
	for err := range errors {
		t.Error(err)
	}

	result, err := store.Pull(t.Context(), 0, 10)
	if err != nil {
		t.Fatal(err)
	}
	if len(result.Records) != 1 || result.Records[0].DeviceID != "device-23" {
		t.Fatalf("latest record = %+v, want device-23", result.Records)
	}
}

func push(t *testing.T, handler http.Handler, changes []Change) *httptest.ResponseRecorder {
	t.Helper()
	body, err := json.Marshal(PushRequest{Changes: changes})
	if err != nil {
		t.Fatal(err)
	}
	request := httptest.NewRequest(http.MethodPost, "/v1/sync/push", bytes.NewReader(body))
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, request)
	return response
}

func decodeResponse(t *testing.T, response *httptest.ResponseRecorder, target any) {
	t.Helper()
	if err := json.Unmarshal(response.Body.Bytes(), target); err != nil {
		t.Fatalf("decode response: %v; body = %s", err, response.Body)
	}
}
