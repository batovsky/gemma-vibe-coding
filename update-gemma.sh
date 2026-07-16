#!/usr/bin/env bash
# Check that Ollama is installed and running, then pull/update Gemma models.
# Usage: ./update-gemma.sh              (auto-selects a model for your hardware)
#        ./update-gemma.sh gemma4:12b   (updates a specific model)
#        ./update-gemma.sh --all        (updates every gemma model you have installed)
set -o pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
# Default model is auto-picked for this machine's RAM/GPU/CPU when possible.
if [ -f "$DIR/pick-model.sh" ]; then
  DEFAULT_MODEL="$(. "$DIR/pick-model.sh" && pick_model)"
else
  DEFAULT_MODEL="gemma4:e2b-it-q4_K_M"
fi
OLLAMA_URL="${OLLAMA_URL:-http://localhost:11434}"
LOG="${TMPDIR:-/tmp}/ollama-serve.log"

fail() { echo "Error: $*" >&2; exit 1; }
server_version() { curl -s --max-time 3 "$OLLAMA_URL/api/version" | python3 -c 'import sys,json; print(json.load(sys.stdin)["version"])' 2>/dev/null; }
model_digest() { ollama list 2>/dev/null | awk -v m="$1" '$1 == m {print $2}'; }

# 1. Ollama installed?
command -v ollama >/dev/null 2>&1 || fail "Ollama is not installed. Get it from https://ollama.com/download"

# 2. Server running — and is it actually Ollama?
if [ -z "$(server_version)" ]; then
  if curl -s -o /dev/null --max-time 3 "$OLLAMA_URL"; then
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
echo "Ollama $(server_version) is running at $OLLAMA_URL"

# 3. Which models to update?
if [ "$1" = "--all" ]; then
  MODELS="$(ollama list | awk 'NR > 1 && $1 ~ /^gemma/ {print $1}')"
  [ -n "$MODELS" ] || fail "no gemma models installed yet. Run: $0 $DEFAULT_MODEL"
else
  MODELS="${1:-${MODEL:-$DEFAULT_MODEL}}"
fi

# 4. Pull each model and report whether anything actually changed.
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

# 5. Smoke test the first model: loads it into memory and asks for a reply.
SMOKE="$(printf '%s\n' $MODELS | head -n 1)"
echo "Testing $SMOKE (first run loads the model — this can take a minute) ..."
REPLY="$(curl -sS --max-time 300 "$OLLAMA_URL/api/generate" \
  -d "{\"model\":\"$SMOKE\",\"prompt\":\"Reply with the single word: ready\",\"stream\":false,\"think\":false,\"options\":{\"num_predict\":10}}" \
  | python3 -c 'import sys,json; d=json.load(sys.stdin); sys.exit("Ollama error: "+d["error"]) if "error" in d else print(d.get("response","").strip())')" || exit 1

printf 'Model replied: %s\n' "$REPLY"
if printf '%s' "$REPLY" | grep -qiw "ready"; then
  echo "All good — $SMOKE is up to date and running."
else
  echo "Note: expected a reply containing 'ready' — the model answered something else, but it is responding."
fi
