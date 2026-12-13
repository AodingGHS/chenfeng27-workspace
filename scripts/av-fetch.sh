#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/av-fetch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
R="$HOME/chenfeng-local/ios27/AvailabilityVersions"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
echo "=== git proxy config ==="
git config --global --get-regexp 'insteadof' 2>/dev/null | head -3
echo
echo "=== fetch pinned commit ==="
timeout 240 git -C "$R" fetch --depth 1 origin 149b1777f3e8c2133042d8e188f72e3adf6a7110 2>&1 | tail -5
echo "fetch rc=$?"
echo
echo "=== checkout ==="
git -C "$R" checkout -q FETCH_HEAD 2>&1 | tail -3
git -C "$R" log -1 --format='HEAD %H%n  %s' 2>&1
echo
echo "=== tree ==="
ls -la "$R" | head -15
echo
echo "=== Makefile head ==="
sed -n '1,40p' "$R/Makefile" 2>/dev/null
echo "AV_FETCH_DONE"
