package syncapi

import (
	"encoding/json"
	"errors"
	"fmt"
	"log"
	"net/http"
	"strconv"
)

const maxRequestBytes = 1 << 20

type Handler struct {
	store *Store
}

func NewHandler(store *Store) http.Handler {
	handler := &Handler{store: store}
	mux := http.NewServeMux()
	mux.HandleFunc("/healthz", handler.health)
	mux.HandleFunc("/v1/sync/push", handler.push)
	mux.HandleFunc("/v1/sync/pull", handler.pull)
	return mux
}

func (h *Handler) health(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodGet {
		methodNotAllowed(w, http.MethodGet)
		return
	}
	writeJSON(w, http.StatusOK, map[string]string{"status": "ok"})
}

func (h *Handler) push(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		methodNotAllowed(w, http.MethodPost)
		return
	}
	r.Body = http.MaxBytesReader(w, r.Body, maxRequestBytes)
	var request PushRequest
	if err := DecodeStrict(r.Body, &request); err != nil {
		var maxBytesError *http.MaxBytesError
		if errors.As(err, &maxBytesError) {
			writeError(w, http.StatusRequestEntityTooLarge, "request body exceeds 1 MiB")
			return
		}
		writeError(w, http.StatusBadRequest, "invalid JSON request: "+err.Error())
		return
	}
	if _, err := NormalizeChanges(request.Changes); err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	applied, cursor, err := h.store.Apply(r.Context(), request.Changes)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "sync push failed")
		return
	}
	writeJSON(w, http.StatusOK, PushResponse{Applied: applied, Cursor: cursor})
}

func (h *Handler) pull(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodGet {
		methodNotAllowed(w, http.MethodGet)
		return
	}
	cursor, err := queryInt64(r, "cursor", 0)
	if err != nil || cursor < 0 {
		writeError(w, http.StatusBadRequest, "cursor must be a non-negative integer")
		return
	}
	limit, err := queryInt64(r, "limit", 100)
	if err != nil || limit < 1 || limit > MaxChangesPerPull {
		writeError(w, http.StatusBadRequest, fmt.Sprintf("limit must be between 1 and %d", MaxChangesPerPull))
		return
	}
	result, err := h.store.Pull(r.Context(), cursor, int(limit))
	if err != nil {
		writeError(w, http.StatusInternalServerError, "sync pull failed")
		return
	}
	writeJSON(w, http.StatusOK, result)
}

func queryInt64(r *http.Request, name string, fallback int64) (int64, error) {
	value := r.URL.Query().Get(name)
	if value == "" {
		return fallback, nil
	}
	parsed, err := strconv.ParseInt(value, 10, 64)
	if err != nil {
		return 0, err
	}
	return parsed, nil
}

func methodNotAllowed(w http.ResponseWriter, allow string) {
	w.Header().Set("Allow", allow)
	writeError(w, http.StatusMethodNotAllowed, "method not allowed")
}

func writeError(w http.ResponseWriter, status int, message string) {
	writeJSON(w, status, map[string]string{"error": message})
}

func writeJSON(w http.ResponseWriter, status int, value any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	if err := json.NewEncoder(w).Encode(value); err != nil {
		log.Printf("encode HTTP response: %v", err)
	}
}
