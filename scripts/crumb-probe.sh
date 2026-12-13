#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== tree layout ==="
T="$HOME/UniXNU/out/chenfeng/tree"
ls -la "$T" || true
echo "--- .cache ---"
ls -la "$T/.cache" 2>&1 | head -20
echo "--- build ---"
ls -la "$T/build" 2>&1 | head -20

echo
echo "=== search for boot.h / start.s anywhere under UniXNU ==="
find "$HOME/UniXNU" -name boot.h -path '*pexpert*' 2>/dev/null | head -10
find "$HOME/UniXNU" -name start.s -path '*arm64*' 2>/dev/null | head -10

echo
echo "=== separate xnu clones? ==="
ls -d "$HOME"/*xnu* 2>/dev/null
ls -d "$HOME"/*XNU* 2>/dev/null
echo "CRUMB_PROBE_DONE"
