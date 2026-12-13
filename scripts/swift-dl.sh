#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/swift-dl.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
D="$HOME/chenfeng-local/toolchains"
mkdir -p "$D"
URL="https://download.swift.org/swift-6.1.2-release/ubuntu2404/swift-6.1.2-RELEASE/swift-6.1.2-RELEASE-ubuntu24.04.tar.gz"
echo "=== HEAD ==="
curl -sSI --max-time 60 "$URL" | head -6
echo
echo "=== download (background-safe, resume) ==="
curl -L --fail --retry 3 --max-time 3000 -C - -o "$D/swift-6.1.2.tar.gz" "$URL" 2>&1 | tail -3
echo "curl rc=$?"
ls -l "$D/swift-6.1.2.tar.gz" 2>/dev/null
echo "SWIFT_DL_DONE"
