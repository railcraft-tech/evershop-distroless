package main

import (
	"net/http"
	"net/http/httptest"
	"testing"
	"time"
)

func TestCheck(t *testing.T) {
	cases := []struct {
		name    string
		handler http.HandlerFunc
		wantErr bool
	}{
		{"ok", func(w http.ResponseWriter, _ *http.Request) { w.WriteHeader(http.StatusOK) }, false},
		{"not found is up", func(w http.ResponseWriter, _ *http.Request) { w.WriteHeader(http.StatusNotFound) }, false},
		{"redirect is not followed", func(w http.ResponseWriter, r *http.Request) {
			http.Redirect(w, r, "http://127.0.0.1:1/", http.StatusFound)
		}, false},
		{"server error", func(w http.ResponseWriter, _ *http.Request) { w.WriteHeader(http.StatusBadGateway) }, true},
		{"too slow", func(w http.ResponseWriter, _ *http.Request) { time.Sleep(300 * time.Millisecond) }, true},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			srv := httptest.NewServer(tc.handler)
			defer srv.Close()
			err := check(srv.URL, 100*time.Millisecond)
			if (err != nil) != tc.wantErr {
				t.Fatalf("check() error = %v, wantErr %v", err, tc.wantErr)
			}
		})
	}
}

func TestCheckRefused(t *testing.T) {
	if err := check("http://127.0.0.1:1/", time.Second); err == nil {
		t.Fatal("expected an error for a closed port")
	}
}
