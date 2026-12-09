package syncapi

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"net/url"
	"os"
	"path/filepath"
	"time"

	_ "modernc.org/sqlite"
)

type Store struct {
	db *sql.DB
}

func OpenStore(path string) (*Store, error) {
	absolutePath, err := filepath.Abs(path)
	if err != nil {
		return nil, fmt.Errorf("resolve database path: %w", err)
	}
	if err := os.MkdirAll(filepath.Dir(absolutePath), 0o700); err != nil {
		return nil, fmt.Errorf("create database directory: %w", err)
	}

	dsn := (&url.URL{Scheme: "file", Path: absolutePath}).String()
	db, err := sql.Open("sqlite", dsn)
	if err != nil {
		return nil, fmt.Errorf("open SQLite database: %w", err)
	}
	db.SetMaxOpenConns(1)
	db.SetMaxIdleConns(1)

	store := &Store{db: db}
	if err := store.migrate(context.Background()); err != nil {
		_ = db.Close()
		return nil, err
	}
	if err := os.Chmod(absolutePath, 0o600); err != nil {
		_ = db.Close()
		return nil, fmt.Errorf("restrict database file permissions: %w", err)
	}
	return store, nil
}

func (s *Store) Close() error {
	return s.db.Close()
}

func (s *Store) migrate(ctx context.Context) error {
	if _, err := s.db.ExecContext(ctx, `PRAGMA busy_timeout = 5000`); err != nil {
		return fmt.Errorf("configure SQLite busy timeout: %w", err)
	}
	if _, err := s.db.ExecContext(ctx, `
		CREATE TABLE IF NOT EXISTS sync_meta (
			id INTEGER PRIMARY KEY CHECK (id = 1),
			revision INTEGER NOT NULL
		);
		INSERT OR IGNORE INTO sync_meta (id, revision) VALUES (1, 0);
		CREATE TABLE IF NOT EXISTS sync_records (
			entity TEXT NOT NULL,
			record_id TEXT NOT NULL,
			updated_at TEXT NOT NULL,
			device_id TEXT NOT NULL,
			deleted INTEGER NOT NULL CHECK (deleted IN (0, 1)),
			payload BLOB NOT NULL,
			revision INTEGER NOT NULL,
			PRIMARY KEY (entity, record_id)
		);
		CREATE INDEX IF NOT EXISTS sync_records_revision_idx
			ON sync_records (revision);
	`); err != nil {
		return fmt.Errorf("migrate SQLite database: %w", err)
	}
	return nil
}

func (s *Store) Apply(ctx context.Context, changes []Change) (int, int64, error) {
	normalized, err := NormalizeChanges(changes)
	if err != nil {
		return 0, 0, err
	}
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return 0, 0, fmt.Errorf("begin sync transaction: %w", err)
	}
	defer tx.Rollback()

	applied := 0
	var cursor int64
	if err := tx.QueryRowContext(ctx, `SELECT revision FROM sync_meta WHERE id = 1`).Scan(&cursor); err != nil {
		return 0, 0, fmt.Errorf("read sync revision: %w", err)
	}

	for _, change := range normalized {
		var currentAt, currentDevice string
		var currentDeleted int
		var currentData []byte
		err := tx.QueryRowContext(ctx, `
			SELECT updated_at, device_id, deleted, payload
			FROM sync_records WHERE entity = ? AND record_id = ?
		`, change.Entity, change.ID).Scan(&currentAt, &currentDevice, &currentDeleted, &currentData)
		if err != nil && !errors.Is(err, sql.ErrNoRows) {
			return 0, 0, fmt.Errorf("read current sync record: %w", err)
		}
		if err == nil {
			shouldApply, err := wins(change, currentAt, currentDevice, currentDeleted != 0, currentData)
			if err != nil {
				return 0, 0, err
			}
			if !shouldApply {
				continue
			}
		}

		if _, err := tx.ExecContext(ctx, `UPDATE sync_meta SET revision = revision + 1 WHERE id = 1`); err != nil {
			return 0, 0, fmt.Errorf("advance sync revision: %w", err)
		}
		if err := tx.QueryRowContext(ctx, `SELECT revision FROM sync_meta WHERE id = 1`).Scan(&cursor); err != nil {
			return 0, 0, fmt.Errorf("read updated sync revision: %w", err)
		}
		deleted := 0
		if change.Deleted {
			deleted = 1
		}
		if _, err := tx.ExecContext(ctx, `
			INSERT INTO sync_records (entity, record_id, updated_at, device_id, deleted, payload, revision)
			VALUES (?, ?, ?, ?, ?, ?, ?)
			ON CONFLICT (entity, record_id) DO UPDATE SET
				updated_at = excluded.updated_at,
				device_id = excluded.device_id,
				deleted = excluded.deleted,
				payload = excluded.payload,
				revision = excluded.revision
		`, change.Entity, change.ID, change.UpdatedAt.Format(time.RFC3339Nano),
			change.DeviceID, deleted, []byte(change.Data), cursor); err != nil {
			return 0, 0, fmt.Errorf("write sync record: %w", err)
		}
		applied++
	}
	if err := tx.Commit(); err != nil {
		return 0, 0, fmt.Errorf("commit sync transaction: %w", err)
	}
	return applied, cursor, nil
}

func wins(incoming Change, currentAt, currentDevice string, currentDeleted bool, currentData []byte) (bool, error) {
	existingAt, err := time.Parse(time.RFC3339Nano, currentAt)
	if err != nil {
		return false, fmt.Errorf("invalid stored updatedAt for %s/%s: %w", incoming.Entity, incoming.ID, err)
	}
	if incoming.UpdatedAt.After(existingAt) {
		return true, nil
	}
	if incoming.UpdatedAt.Before(existingAt) {
		return false, nil
	}
	if incoming.DeviceID != currentDevice {
		return incoming.DeviceID > currentDevice, nil
	}
	if incoming.Deleted != currentDeleted {
		return incoming.Deleted, nil
	}
	if string(incoming.Data) != string(currentData) {
		return string(incoming.Data) > string(currentData), nil
	}
	return false, nil
}

func (s *Store) Pull(ctx context.Context, cursor int64, limit int) (PullResponse, error) {
	if cursor < 0 {
		return PullResponse{}, errors.New("cursor must not be negative")
	}
	if limit < 1 || limit > MaxChangesPerPull {
		return PullResponse{}, fmt.Errorf("limit must be between 1 and %d", MaxChangesPerPull)
	}

	rows, err := s.db.QueryContext(ctx, `
		SELECT entity, record_id, updated_at, device_id, deleted, payload, revision
		FROM sync_records WHERE revision > ?
		ORDER BY revision LIMIT ?
	`, cursor, limit+1)
	if err != nil {
		return PullResponse{}, fmt.Errorf("query sync records: %w", err)
	}
	defer rows.Close()

	result := PullResponse{Records: make([]Record, 0, limit), Cursor: cursor}
	for rows.Next() {
		var change Change
		var updatedAt string
		var deleted int
		var payload []byte
		var revision int64
		if err := rows.Scan(
			&change.Entity, &change.ID, &updatedAt, &change.DeviceID,
			&deleted, &payload, &revision,
		); err != nil {
			return PullResponse{}, fmt.Errorf("scan sync record: %w", err)
		}
		if len(result.Records) == limit {
			result.HasMore = true
			break
		}
		change.UpdatedAt, err = time.Parse(time.RFC3339Nano, updatedAt)
		if err != nil {
			return PullResponse{}, fmt.Errorf("parse stored updatedAt: %w", err)
		}
		change.Deleted = deleted != 0
		change.Data = json.RawMessage(payload)
		result.Records = append(result.Records, Record{Change: change, Revision: revision})
		result.Cursor = revision
	}
	if err := rows.Err(); err != nil {
		return PullResponse{}, fmt.Errorf("iterate sync records: %w", err)
	}
	return result, nil
}
