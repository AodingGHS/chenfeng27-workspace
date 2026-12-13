#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/manifest-cache.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== BuildManifest files under the UniXNU out tree =="
find "$HOME/UniXNU/out" -maxdepth 4 -name "BuildManifest*" 2>/dev/null | head -10
echo
echo "== ipsw-related caches =="
find "$HOME/UniXNU/out" -maxdepth 3 -type d -name "*ipsw*" 2>/dev/null | head -5
ls -la "$HOME/UniXNU/out/ipsw/" 2>/dev/null | head -10
echo
echo "== chenfeng out dirs =="
ls -la "$HOME/UniXNU/out/chenfeng/" 2>/dev/null | head -12
echo "MANIFEST_CACHE_DONE"
