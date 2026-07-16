#!/usr/bin/env bash
# Usage: ./gen-game.sh "your prompt" output.html
set -o pipefail
PROMPT="$1"; OUT="${2:-game.html}"
if [ -z "$PROMPT" ]; then
  echo "Usage: $0 \"your prompt\" [output.html]" >&2
  exit 1
fi
curl -sS http://localhost:11434/api/generate -d "$(python3 -c 'import json,sys; print(json.dumps({"model":"gemma4:e2b-it-q4_K_M","prompt":"Output ONLY a complete self-contained HTML file (inline CSS+JS, no external deps). "+sys.argv[1],"stream":False,"think":False,"options":{"num_predict":6000}}))' "$PROMPT")" \
 | python3 -c '
import sys
import json
import re
raw = sys.stdin.read()
if not raw.strip():
    sys.exit("Error: empty response from Ollama at http://localhost:11434 — is it running? Try: ollama serve")
try:
    d = json.loads(raw)
except json.JSONDecodeError:
    sys.exit("Error: unexpected response from Ollama:\n" + raw[:500])
if "error" in d:
    sys.exit("Ollama error: " + d["error"] + "\nTry: ollama pull gemma4:e2b-it-q4_K_M")
r = d.get("response", "")
if not r.strip():
    sys.exit("Error: Ollama returned an empty response — try again or rephrase the prompt")
m = re.search(r"<!DOCTYPE.*?</html>", r, re.S | re.I)
with open(sys.argv[1], "w") as f:
    f.write(m.group(0) if m else r)
print("written:", sys.argv[1])
' "$OUT"
