package main

import (
	"errors"
	"log"
	"net/http"
	"os"
	"time"

	"github.com/nandparticles/dayo/server/internal/syncapi"
)

func main() {
	databasePath := envOrDefault("DAYO_DATABASE_PATH", "dayo.db")
	listenAddress := envOrDefault("DAYO_LISTEN_ADDR", "127.0.0.1:8080")

	store, err := syncapi.OpenStore(databasePath)
	if err != nil {
		log.Fatal(err)
	}
	defer func() {
		if err := store.Close(); err != nil {
			log.Printf("close database: %v", err)
		}
	}()

	server := &http.Server{
		Addr:              listenAddress,
		Handler:           syncapi.NewHandler(store),
		ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout:       15 * time.Second,
		WriteTimeout:      15 * time.Second,
		IdleTimeout:       60 * time.Second,
	}
	log.Printf("Dayo sync API listening on %s", listenAddress)
	if err := server.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
		log.Fatal(err)
	}
}

func envOrDefault(name, fallback string) string {
	if value := os.Getenv(name); value != "" {
		return value
	}
	return fallback
}
