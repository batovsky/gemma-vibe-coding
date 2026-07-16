#!/usr/bin/env bash
# Check that Ollama is reachable, then (for a local server) pull/update Gemma
# models and smoke-test them.
#
# Usage: ./update-gemma.sh              (auto-selects a model for your hardware)
#        ./update-gemma.sh gemma4:12b   (updates a specific model)
#        ./update-gemma.sh --all        (updates every gemma model you have installed)
#
# Remote server (public IP or Cloud Run) — skips install/start/pull and just
# verifies the endpoint answers with the chosen model:
#        OLLAMA_URL=http://1.2.3.4:11434 ./update-gemma.sh gemma4:12b
#        OLLAMA_URL=https://my-svc.run.app \
#          OLLAMA_TOKEN="$(gcloud auth print-identity-token)" ./update-gemma.sh gemma4:12b
set -o pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
OLLAMA_URL="${OLLAMA_URL:-http://0.0.0.0:11434}"
LOG="${TMPDIR:-/tmp}/ollama-serve.log"

# Is the endpoint on this machine? (Only then can we install/start/pull.)
case "$OLLAMA_URL" in
  *localhost*|*127.0.0.1*|*0.0.0.0*|*"[::1]"*) IS_LOCAL=1 ;;
  *) IS_LOCAL=0 ;;
esac

# Default model is auto-picked from local hardware — but only for a local server.
if [ "$IS_LOCAL" = 1 ] && [ -f "$DIR/pick-model.sh" ]; then
  DEFAULT_MODEL="$(. "$DIR/pick-model.sh" && pick_model)"
else
  DEFAULT_MODEL="gemma4:e2b-it-q4_K_M"
fi

fail() { echo "Error: $*" >&2; exit 1; }
# curl with an optional bearer token (for protected endpoints like Cloud Run).
curl_ollama() {
  if [ -n "${OLLAMA_TOKEN:-}" ]; then
    curl -H "Authorization: Bearer ${OLLAMA_TOKEN}" "$@"
  else
    curl "$@"
  fi
}
server_version() { curl_ollama -s --max-time 5 "$OLLAMA_URL/api/version" | python3 -c 'import sys,json; print(json.load(sys.stdin)["version"])' 2>/dev/null; }
model_digest() { ollama list 2>/dev/null | awk -v m="$1" '$1 == m {print $2}'; }

# --- reach the server -----------------------------------------------------

if [ "$IS_LOCAL" = 1 ]; then
  command -v ollama >/dev/null 2>&1 || fail "Ollama is not installed. Get it from https://ollama.com/download"
  if [ -z "$(server_version)" ]; then
    if curl_ollama -s -o /dev/null --max-time 3 "$OLLAMA_URL"; then
      fail "something answers at $OLLAMA_URL but it doesn't look like Ollama. Is another app using the port?"
    fi
    echo "Ollama is not running — starting it..."
    if [ "$(uname)" = "Darwin" ] && open -a Ollama 2>/dev/null; then
      : # macOS app brings up the server
    elif command -v systemctl >/dev/null 2>&1 && systemctl start ollama 2>/dev/null; then
      : # Linux systemd service
    else
      nohup ollama serve >"$LOG" 2>&1 &
      echo "(server log: $LOG)"
    fi
    i=0
    until [ -n "$(server_version)" ]; do
      i=$((i + 1))
      [ "$i" -ge 15 ] && fail "Ollama did not start within 30s. Check $LOG or run 'ollama serve' manually."
      sleep 2
    done
  fi
else
  # Remote: we can't manage the process, only check it's reachable.
  [ -n "$(server_version)" ] || fail "cannot reach an Ollama server at $OLLAMA_URL. Check the URL, network, and (for Cloud Run) that OLLAMA_TOKEN is set."
fi
echo "Ollama $(server_version) is reachable at $OLLAMA_URL"

# --- choose models --------------------------------------------------------

if [ "$1" = "--all" ]; then
  [ "$IS_LOCAL" = 1 ] || fail "--all only works against a local server (it lists locally installed models)."
  MODELS="$(ollama list | awk 'NR > 1 && $1 ~ /^gemma/ {print $1}')"
  [ -n "$MODELS" ] || fail "no gemma models installed yet. Run: $0 $DEFAULT_MODEL"
else
  MODELS="${1:-${MODEL:-$DEFAULT_MODEL}}"
fi

# --- pull (local only) ----------------------------------------------------

if [ "$IS_LOCAL" = 1 ]; then
  for M in $MODELS; do
    BEFORE="$(model_digest "$M")"
    echo "Checking $M for updates ..."
    ollama pull "$M" || fail "could not pull $M. Check the name (https://ollama.com/library/gemma4/tags) and free disk space."
    AFTER="$(model_digest "$M")"
    if [ -z "$BEFORE" ]; then
      echo "$M: downloaded (new install)."
    elif [ "$BEFORE" = "$AFTER" ]; then
      echo "$M: already up to date."
    else
      echo "$M: updated ($BEFORE -> $AFTER)."
    fi
  done
else
  echo "Remote server — skipping pull (the server manages its own models)."
fi

# --- smoke test the first model -------------------------------------------

SMOKE="$(printf '%s\n' $MODELS | head -n 1)"
echo "Testing $SMOKE (first run loads the model — this can take a minute) ..."
REPLY="$(curl_ollama -sS --max-time 300 "$OLLAMA_URL/api/generate" \
  -d "{\"model\":\"$SMOKE\",\"prompt\":\"Reply with the single word: ready\",\"stream\":false,\"think\":false,\"options\":{\"num_predict\":10}}" \
  | python3 -c 'import sys,json; d=json.load(sys.stdin); sys.exit("Ollama error: "+d["error"]) if "error" in d else print(d.get("response","").strip())')" || exit 1

printf 'Model replied: %s\n' "$REPLY"
if printf '%s' "$REPLY" | grep -qiw "ready"; then
  echo "All good — $SMOKE is reachable and running at $OLLAMA_URL."
else
  echo "Note: expected a reply containing 'ready' — the model answered something else, but it is responding."
fi
