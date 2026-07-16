# Source this to talk to your private Cloud Run Gemma server:
#   source env.sh
#   gemma "Say hello in 3 words"
#
# The service is private, so every call needs a fresh identity token
# (tokens expire ~1h, so we re-mint on each call).

# Resolve the service URL from Terraform output (run from this dir).
export GEMMA_URL="$(terraform output -raw service_url 2>/dev/null)"

# Which model to ask for (must match the one baked into the image).
export GEMMA_MODEL="${GEMMA_MODEL:-gemma4:12b-it-q4_K_M}"

if [ -z "${GEMMA_URL}" ]; then
  echo "GEMMA_URL is empty — run 'terraform apply' first (in this dir)." >&2
fi

# Raw generate call, returns the model's completion text.
gemma() {
  local prompt="$1"
  local token
  token="$(gcloud auth print-identity-token)"
  curl -s -H "Authorization: Bearer ${token}" \
    "${GEMMA_URL}/api/generate" \
    -d "$(python3 -c "import json,sys; print(json.dumps({'model':'${GEMMA_MODEL}','prompt':sys.argv[1],'stream':False,'think':False}))" "$prompt")" \
    | python3 -c "import sys,json; print(json.load(sys.stdin).get('response','').strip())"
}

# List models available on the server (also a quick auth check).
gemma_tags() {
  local token
  token="$(gcloud auth print-identity-token)"
  curl -s -H "Authorization: Bearer ${token}" "${GEMMA_URL}/api/tags"
}
