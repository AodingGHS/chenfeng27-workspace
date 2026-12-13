#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ipsw-probe.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export https_proxy="http://$GW:7890" http_proxy="http://$GW:7890"
echo "gateway: $GW"
URL='https://updates.cdn-apple.com/2025SpringFCS/fullrestores/122-77166/DCA6CFE8-90E9-4B92-880D-3DE171798E40/iPad_Pro_HFR_17.7.11_21H461_Restore.ipsw'
echo "=== HEAD ==="
timeout 60 curl -sI "$URL" 2>&1 | head -10
echo "=== range probe (first 1 MiB) ==="
timeout 90 curl -s -r 0-1048575 -o /tmp/ipsw-probe.bin -w 'http=%{http_code} bytes=%{size_download} speed=%{speed_download}\n' "$URL" 2>&1 | tail -2
ls -l /tmp/ipsw-probe.bin 2>/dev/null
echo "IPSW_PROBE_DONE"
