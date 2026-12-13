#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ipsw-cache-dirs.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== ~/.cache entries mentioning ipsw/unixnu =="
ls -la "$HOME/.cache" 2>/dev/null | head -15
find "$HOME/.cache" -maxdepth 3 -iname "*ipsw*" -o -maxdepth 3 -iname "*unixnu*" 2>/dev/null | head -10
echo
echo "== any BuildManifest on disk (home) =="
find "$HOME" -maxdepth 4 -name "BuildManifest*" -o -maxdepth 4 -name "*.plist" 2>/dev/null | grep -i -E "manifest|ipsw" | head -10
echo "IPSW_CACHE_DIRS_DONE"
