#!/usr/bin/env bash
# Check that Ollama is installed and running, then pull/update the Gemma model.
# Usage: ./update-gemma.sh              (updates the workshop default model)
#        ./update-gemma.sh gemma4:12b   (updates a specific model)
#        MODEL=gemma4:12b ./update-gemma.sh
set -o pipefail
MODEL="${1:-${MODEL:-gemma4:e2b-it-q4_K_M}}"
OLLAMA_URL="http://localhost:11434"

# 1. Ollama installed?
if ! command -v ollama >/dev/null 2>&1; then
  echo "Error: Ollama is not installed. Get it from https://ollama.com/download" >&2
  exit 1
fi

# 2. Server running? If not, try to start it.
if ! curl -s -o /dev/null --max-time 3 "$OLLAMA_URL"; then
  echo "Ollama is not running — starting it..."
  if [ "$(uname)" = "Darwin" ] && [ -d /Applications/Ollama.app ]; then
    open -a Ollama
  else
    nohup ollama serve >/dev/null 2>&1 &
  fi
  # wait up to 30s for the server to come up
  i=0
  until curl -s -o /dev/null --max-time 2 "$OLLAMA_URL"; do
    i=$((i + 1))
    if [ "$i" -ge 15 ]; then
      echo "Error: Ollama did not start within 30s. Try running 'ollama serve' manually." >&2
      exit 1
    fi
    sleep 2
  done
fi
echo "Ollama is running at $OLLAMA_URL"

# 3. Pull the model (also fetches updates if a newer version exists).
echo "Updating $MODEL ..."
if ! ollama pull "$MODEL"; then
  echo "Error: could not pull $MODEL. Check the name (https://ollama.com/library/gemma4/tags)." >&2
  exit 1
fi

# 4. Smoke test: make sure the model actually answers.
echo "Testing $MODEL ..."
REPLY="$(curl -sS --max-time 300 "$OLLAMA_URL/api/generate" \
  -d "{\"model\":\"$MODEL\",\"prompt\":\"Reply with the single word: ready\",\"stream\":false,\"think\":false,\"options\":{\"num_predict\":10}}" \
  | python3 -c 'import sys,json; d=json.load(sys.stdin); sys.exit("Ollama error: "+d["error"]) if "error" in d else print(d.get("response","").strip())')" || exit 1

echo "Model replied: $REPLY"
echo "All good — $MODEL is up to date and running."
