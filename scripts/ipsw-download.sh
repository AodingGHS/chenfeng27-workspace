#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ipsw-download.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export https_proxy="http://$GW:7890" http_proxy="http://$GW:7890"
OUT="$HOME/UniXNU/out/ipsw/iPad_Pro_HFR_17.7.11_21H461_Restore.ipsw"
URL='https://updates.cdn-apple.com/2025SpringFCS/fullrestores/122-77166/DCA6CFE8-90E9-4B92-880D-3DE171798E40/iPad_Pro_HFR_17.7.11_21H461_Restore.ipsw'
mkdir -p "$(dirname "$OUT")"
echo "downloading to $OUT $(date)"
curl -L -C - --retry 5 --retry-delay 3 -o "$OUT" "$URL" 2>&1 | tail -3
echo "rc=$?"
ls -l "$OUT"
sha256sum "$OUT" | cut -c1-32
echo "IPSW_DOWNLOAD_DONE $(date)"
