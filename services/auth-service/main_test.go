package main

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

// O /health deve responder 200 e {"status":"ok"}
func TestHealthHandler(t *testing.T) {
	app := &App{} // o /health não usa o banco, então não precisa de DB
	req := httptest.NewRequest(http.MethodGet, "/health", nil)
	rec := httptest.NewRecorder()

	app.healthHandler(rec, req)

	if rec.Code != http.StatusOK {
		t.Fatalf("status esperado 200, recebido %d", rec.Code)
	}
	if !strings.Contains(rec.Body.String(), `"status":"ok"`) {
		t.Fatalf("corpo inesperado: %s", rec.Body.String())
	}
}

// A chave gerada deve ter o prefixo tm_key_ e 64 caracteres hexadecimais
func TestGenerateAPIKey(t *testing.T) {
	key, err := generateAPIKey()
	if err != nil {
		t.Fatalf("erro ao gerar chave: %v", err)
	}
	if !strings.HasPrefix(key, "tm_key_") {
		t.Fatalf("prefixo esperado tm_key_, chave: %s", key)
	}
	if len(key) != len("tm_key_")+64 {
		t.Fatalf("tamanho inesperado: %d", len(key))
	}
}

// O hash deve ser sempre o mesmo para a mesma chave (64 caracteres)
func TestHashAPIKey(t *testing.T) {
	h1 := hashAPIKey("tm_key_teste")
	h2 := hashAPIKey("tm_key_teste")
	if h1 != h2 {
		t.Fatal("o hash deveria ser determinístico")
	}
	if len(h1) != 64 {
		t.Fatalf("hash deveria ter 64 caracteres, tem %d", len(h1))
	}
}