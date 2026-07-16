#!/usr/bin/env bash
# Usage: ./gen-game.sh "your prompt" output.html
# By default the model is auto-selected for your hardware (RAM/GPU/CPU).
# Override it with:            MODEL=gemma4:12b ./gen-game.sh "..." out.html
# Use a remote server:         OLLAMA_URL=http://1.2.3.4:11434 ./gen-game.sh "..."
# Private Cloud Run service:   OLLAMA_URL=https://my-svc.run.app \
#                              OLLAMA_TOKEN="$(gcloud auth print-identity-token)" ./gen-game.sh "..."
set -o pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
OLLAMA_URL="${OLLAMA_URL:-http://0.0.0.0:11434}"
PROMPT="$1"; OUT="${2:-game.html}"
if [ -z "$PROMPT" ]; then
  echo "Usage: $0 \"your prompt\" [output.html]" >&2
  exit 1
fi
# Auto-pick a model for this machine — but only for a LOCAL server, since
# detecting this laptop's hardware tells us nothing about a remote one.
case "$OLLAMA_URL" in
  *localhost*|*127.0.0.1*|*0.0.0.0*|*"[::1]"*) IS_LOCAL=1 ;;
  *) IS_LOCAL=0 ;;
esac
if [ -z "${MODEL:-}" ] && [ "$IS_LOCAL" = 1 ] && [ -f "$DIR/pick-model.sh" ]; then
  MODEL="$(. "$DIR/pick-model.sh" && pick_model)"
fi
MODEL="${MODEL:-gemma4:e2b-it-q4_K_M}"
# Add a bearer token header when talking to a protected (e.g. Cloud Run) endpoint.
AUTH=()
[ -n "${OLLAMA_TOKEN:-}" ] && AUTH=(-H "Authorization: Bearer ${OLLAMA_TOKEN}")
curl -sS "${AUTH[@]}" "$OLLAMA_URL/api/generate" -d "$(python3 -c 'import json,sys; print(json.dumps({"model":sys.argv[1],"prompt":"Output ONLY a complete self-contained HTML file (inline CSS+JS, no external deps). "+sys.argv[2],"stream":False,"think":False,"options":{"num_predict":6000}}))' "$MODEL" "$PROMPT")" \
 | python3 -c '
import sys
import json
import re
raw = sys.stdin.read()
if not raw.strip():
    sys.exit("Error: empty response from Ollama at " + sys.argv[3] + " — is it running/reachable? For a local server try: ollama serve")
try:
    d = json.loads(raw)
except json.JSONDecodeError:
    sys.exit("Error: unexpected response from Ollama:\n" + raw[:500])
if "error" in d:
    sys.exit("Ollama error: " + d["error"] + "\nTry: ollama pull " + sys.argv[2])
r = d.get("response", "")
if not r.strip():
    sys.exit("Error: Ollama returned an empty response — try again or rephrase the prompt")
m = re.search(r"<!DOCTYPE.*?</html>", r, re.S | re.I)
with open(sys.argv[1], "w") as f:
    f.write(m.group(0) if m else r)
print("written:", sys.argv[1])
' "$OUT" "$MODEL" "$OLLAMA_URL"
