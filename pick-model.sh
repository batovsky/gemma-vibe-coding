#!/usr/bin/env bash
# Detect this machine's OS, RAM, CPU cores and GPU, then recommend a Gemma 4 model.
#
# Run directly to see the recommendation:   ./pick-model.sh
# Or source it and call pick_model:          . ./pick-model.sh; MODEL="$(pick_model)"
#
# Selection is driven mainly by usable memory (Ollama needs roughly the model's
# file size in RAM, or VRAM when a GPU can offload it) and by whether a GPU is
# present — the big models are painfully slow on CPU alone.
#
# Works on macOS, Linux, WSL and Windows (Git Bash). Written for bash 3.2.

# --- detection ------------------------------------------------------------

hw_os() {
  case "$(uname -s 2>/dev/null)" in
    Darwin) echo macos ;;
    Linux)
      if grep -qi microsoft /proc/version 2>/dev/null; then echo wsl; else echo linux; fi ;;
    MINGW*|MSYS*|CYGWIN*) echo windows ;;
    *) echo unknown ;;
  esac
}

# Total physical RAM in whole GB (0 if it can't be determined).
hw_ram_gb() {
  local bytes kb
  case "$1" in
    macos)
      bytes="$(sysctl -n hw.memsize 2>/dev/null)"
      [ -n "$bytes" ] && echo $(( bytes / 1073741824 )) || echo 0 ;;
    linux|wsl)
      kb="$(awk '/^MemTotal/{print $2; exit}' /proc/meminfo 2>/dev/null)"
      [ -n "$kb" ] && echo $(( kb / 1048576 )) || echo 0 ;;
    windows)
      bytes="$(wmic ComputerSystem get TotalPhysicalMemory 2>/dev/null | tr -dc '0-9')"
      [ -z "$bytes" ] && bytes="$(powershell.exe -NoProfile -Command '(Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory' 2>/dev/null | tr -dc '0-9')"
      [ -n "$bytes" ] && echo $(( bytes / 1073741824 )) || echo 0 ;;
    *) echo 0 ;;
  esac
}

hw_cpu_cores() {
  case "$1" in
    macos)        sysctl -n hw.ncpu 2>/dev/null || echo 0 ;;
    linux|wsl)    nproc 2>/dev/null || awk '/^processor/{n++} END{print n+0}' /proc/cpuinfo 2>/dev/null || echo 0 ;;
    windows)      echo "${NUMBER_OF_PROCESSORS:-0}" ;;
    *)            echo 0 ;;
  esac
}

# Echoes GPU VRAM in whole GB, or 0 if no usable GPU is found.
# On Apple Silicon the GPU shares system RAM (unified memory), so we report
# most of RAM as available VRAM.
hw_gpu_vram_gb() {
  local os="$1" ram="$2" mib total
  # NVIDIA (any OS with nvidia-smi on PATH)
  if command -v nvidia-smi >/dev/null 2>&1; then
    mib="$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>/dev/null \
           | tr -dc '0-9\n' | sort -rn | head -n1)"
    if [ -n "$mib" ] && [ "$mib" -gt 0 ] 2>/dev/null; then
      echo $(( mib / 1024 )); return
    fi
  fi
  # Apple Silicon: unified memory. Treat ~75% of RAM as GPU-usable.
  if [ "$os" = "macos" ] && sysctl -n hw.optional.arm64 2>/dev/null | grep -q 1; then
    echo $(( ram * 3 / 4 )); return
  fi
  echo 0
}

# --- selection ------------------------------------------------------------

# Args: ram_gb gpu_vram_gb  ->  echoes a model tag on stdout.
pick_model_for() {
  local ram="$1" vram="$2"
  # With a capable GPU, memory offload makes the larger models practical.
  if [ "$vram" -ge 22 ] && [ "$ram" -ge 32 ]; then echo "gemma4:31b"; return; fi
  if [ "$vram" -ge 18 ] && [ "$ram" -ge 24 ]; then echo "gemma4:26b"; return; fi
  if [ "$vram" -ge 8 ];                        then echo "gemma4:12b"; return; fi
  # CPU-bound: keep it responsive for a workshop.
  if [ "$ram" -ge 16 ]; then echo "gemma4:e4b-it-q4_K_M"; return; fi
  echo "gemma4:e2b-it-q4_K_M"
}

# Runs detection and prints the recommended model to stdout.
# A human-readable summary goes to stderr so `MODEL="$(pick_model)"` stays clean.
pick_model() {
  local os ram cores vram model
  os="$(hw_os)"
  ram="$(hw_ram_gb "$os")"
  cores="$(hw_cpu_cores "$os")"
  vram="$(hw_gpu_vram_gb "$os" "$ram")"
  model="$(pick_model_for "$ram" "$vram")"

  {
    echo "Detected: os=$os, ram=${ram}GB, cpu=${cores} cores, gpu-vram=${vram}GB"
    [ "$ram" -lt 8 ] && echo "Warning: under 8 GB RAM — even the smallest model may swap and run slowly."
    echo "Recommended model: $model"
  } >&2

  echo "$model"
}

# When executed (not sourced), print the recommendation (model to stdout, summary to stderr).
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
  pick_model
fi
