#!/usr/bin/env bash
# Usage: ./gen-game.sh "your prompt" output.html
PROMPT="$1"; OUT="${2:-game.html}"
curl -s http://localhost:11434/api/generate -d "$(python3 -c 'import json,sys; print(json.dumps({"model":"gemma4:e2b-it-q4_K_M","prompt":"Output ONLY a complete self-contained HTML file (inline CSS+JS, no external deps). "+sys.argv[1],"stream":False,"think":False,"options":{"num_predict":6000}}))' "$PROMPT")" \
 | python3 -c 'import sys,json,re; r=json.load(sys.stdin).get("response",""); m=re.search(r"<!DOCTYPE.*?</html>", r, re.S|re.I); open(sys.argv[1],"w").write(m.group(0) if m else r); print("written:", sys.argv[1])' "$OUT"
