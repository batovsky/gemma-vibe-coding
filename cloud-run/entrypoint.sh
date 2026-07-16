#!/usr/bin/env bash
# Cloud Run entrypoint for the Ollama Gemma server.
set -euo pipefail

# Cloud Run injects PORT; Ollama binds via OLLAMA_HOST. Default to 8080.
export OLLAMA_HOST="0.0.0.0:${PORT:-8080}"

# Keep the model resident so the first request after a cold start does not
# also pay an unload/reload cycle.
export OLLAMA_KEEP_ALIVE="${OLLAMA_KEEP_ALIVE:--1}"

echo "Starting ollama on ${OLLAMA_HOST}, model=${MODEL:-<none>}"
exec ollama serve
