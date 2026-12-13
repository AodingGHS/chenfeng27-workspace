#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/device-repo-probe-build.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
cd "$HOME/UniXNU" || exit 1
echo "=== build kernel (probe) $(date) ==="
timeout 1500 ./unixnu build kernel -D "$W/device-repos/UniXNU-chenfeng27-probe" -j 16 2>&1 | tail -60
echo "exit=$?"
echo "=== output tree ==="
OUT="$HOME/UniXNU/out/chenfeng27/ipados-27.0.1-24A446/chenfeng27"
ls "$OUT" 2>/dev/null | head -20
echo "=== logs ==="
ls -t "$OUT"/logs/*.log 2>/dev/null | head -5
echo "=== first error lines ==="
for f in $(ls -t "$OUT"/logs/*.log 2>/dev/null | head -3); do
  echo "--- $f"
  grep -n -m 5 -E 'error:|fatal error:|Error|Traceback' "$f" | head -8
done
echo "DEVICE_REPO_PROBE_BUILD_DONE $(date)"
