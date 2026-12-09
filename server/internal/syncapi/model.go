package syncapi

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"strings"
	"time"
)

const (
	EntityHistory  = "history"
	EntityLibrary  = "library"
	EntitySettings = "settings"

	MaxChangesPerPush = 500
	MaxChangesPerPull = 500
)

type Change struct {
	Entity    string          `json:"entity"`
	ID        string          `json:"id"`
	UpdatedAt time.Time       `json:"updatedAt"`
	DeviceID  string          `json:"deviceId"`
	Deleted   bool            `json:"deleted,omitempty"`
	Data      json.RawMessage `json:"data"`
}

type Record struct {
	Change
	Revision int64 `json:"revision"`
}

type PushRequest struct {
	Changes []Change `json:"changes"`
}

type PushResponse struct {
	Applied int   `json:"applied"`
	Cursor  int64 `json:"cursor"`
}

type PullResponse struct {
	Records []Record `json:"records"`
	Cursor  int64    `json:"cursor"`
	HasMore bool     `json:"hasMore"`
}

func DecodeStrict(reader io.Reader, target any) error {
	decoder := json.NewDecoder(reader)
	decoder.DisallowUnknownFields()
	if err := decoder.Decode(target); err != nil {
		return err
	}
	var trailing any
	if err := decoder.Decode(&trailing); !errors.Is(err, io.EOF) {
		if err == nil {
			return errors.New("request must contain exactly one JSON value")
		}
		return err
	}
	return nil
}

func NormalizeChanges(changes []Change) ([]Change, error) {
	if len(changes) == 0 {
		return nil, errors.New("changes must not be empty")
	}
	if len(changes) > MaxChangesPerPush {
		return nil, fmt.Errorf("changes exceeds maximum of %d", MaxChangesPerPush)
	}

	normalized := make([]Change, len(changes))
	for i, change := range changes {
		if change.Entity != EntityHistory && change.Entity != EntityLibrary && change.Entity != EntitySettings {
			return nil, fmt.Errorf("changes[%d].entity is unsupported", i)
		}
		if change.ID == "" || len(change.ID) > 512 || strings.TrimSpace(change.ID) != change.ID {
			return nil, fmt.Errorf("changes[%d].id must be non-empty, trimmed, and at most 512 bytes", i)
		}
		if change.UpdatedAt.IsZero() {
			return nil, fmt.Errorf("changes[%d].updatedAt is required", i)
		}
		if change.DeviceID == "" || len(change.DeviceID) > 128 || strings.TrimSpace(change.DeviceID) != change.DeviceID {
			return nil, fmt.Errorf("changes[%d].deviceId must be non-empty, trimmed, and at most 128 bytes", i)
		}
		if change.Deleted {
			if len(change.Data) != 0 && !bytes.Equal(bytes.TrimSpace(change.Data), []byte("null")) {
				return nil, fmt.Errorf("changes[%d].data must be null for a deletion", i)
			}
			change.Data = json.RawMessage("null")
		} else {
			canonical, err := canonicalObject(change.Data)
			if err != nil {
				return nil, fmt.Errorf("changes[%d].data: %w", i, err)
			}
			change.Data = canonical
		}
		change.UpdatedAt = change.UpdatedAt.UTC()
		normalized[i] = change
	}
	return normalized, nil
}

func canonicalObject(raw json.RawMessage) (json.RawMessage, error) {
	if len(raw) == 0 {
		return nil, errors.New("is required")
	}
	decoder := json.NewDecoder(bytes.NewReader(raw))
	decoder.UseNumber()
	var value any
	if err := decoder.Decode(&value); err != nil {
		return nil, errors.New("must be a JSON object")
	}
	if _, ok := value.(map[string]any); !ok {
		return nil, errors.New("must be a JSON object")
	}
	var trailing any
	if err := decoder.Decode(&trailing); !errors.Is(err, io.EOF) {
		return nil, errors.New("must contain exactly one JSON object")
	}
	encoded, err := json.Marshal(value)
	if err != nil {
		return nil, fmt.Errorf("encode JSON object: %w", err)
	}
	return encoded, nil
}
