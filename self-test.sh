#!/usr/bin/env bash
# Self-test scenario: surf through a range of simulated laptops and confirm
# pick-model.sh recommends a sensible Gemma 4 model for each. No Ollama or
# network needed — this only exercises the selection logic.
#
# Usage: ./self-test.sh
set -o pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=pick-model.sh
. "$DIR/pick-model.sh"

pass=0; fail=0
# Each row: description | ram_gb | gpu_vram_gb | expected_model
run() {
  local desc="$1" ram="$2" vram="$3" want="$4" got
  got="$(pick_model_for "$ram" "$vram")"
  if [ "$got" = "$want" ]; then
    printf 'ok   %-38s -> %s\n' "$desc" "$got"; pass=$((pass + 1))
  else
    printf 'FAIL %-38s -> %s (expected %s)\n' "$desc" "$got" "$want"; fail=$((fail + 1))
  fi
}

echo "Simulated laptop profiles:"
run "4GB netbook, no GPU"          4   0  "gemma4:e2b-it-q4_K_M"
run "8GB laptop, no GPU"           8   0  "gemma4:e2b-it-q4_K_M"
run "16GB laptop, no GPU"          16  0  "gemma4:e4b-it-q4_K_M"
run "32GB workstation, no GPU"     32  0  "gemma4:e4b-it-q4_K_M"
run "16GB + 8GB gaming GPU"        16  8  "gemma4:12b"
run "16GB Apple Silicon (12GB)"    16  12 "gemma4:12b"
run "32GB + 24GB GPU (RTX 4090)"   32  24 "gemma4:31b"
run "32GB + 18GB GPU"              32  18 "gemma4:26b"
run "64GB Apple Silicon (48GB)"    64  48 "gemma4:31b"

echo
echo "Passed: $pass  Failed: $fail"
[ "$fail" -eq 0 ]
