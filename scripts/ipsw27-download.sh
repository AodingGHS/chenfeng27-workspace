#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ipsw27-download.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export https_proxy="http://$GW:7890" http_proxy="http://$GW:7890"
URL='https://updates.cdn-apple.com/2026FallFCS/6074e110-d48d-40c2-b0e8-b611520941a3/iPad17,1,iPad17,2,iPad17,3,iPad17,4_27.0.1_24A446_Restore.ipsw'
OUT="$HOME/UniXNU/out/ipsw/iPad_27.0.1_24A446_Restore.ipsw"
echo "HEAD:"
timeout 60 curl -sI "$URL" | head -6
mkdir -p "$(dirname "$OUT")"
echo "downloading $(date)"
curl -L -C - --retry 5 --retry-delay 3 -o "$OUT" "$URL" 2>&1 | tail -2
ls -l "$OUT"
echo "IPSW27_DOWNLOAD_DONE $(date)"
