#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/derive-iphone.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
DEST="$W/build-logs/ci-macos/artifacts"
P=$(find "$DEST" -name 'prelink.log' | head -1)
echo "prelink.log: $P"

echo
echo "=== record summary (correct tab counts) ==="
sed 's/\x1b\[[0-9;]*m//g' "$P" | awk -F'\t' '
  /^missing/{m++} /^stubbed/{s++}
  /^missing/{mo[$2]++} /^stubbed/{so[$2]++}
  END{print "missing sites:", m, " stubbed sites:", s; print "missing owners:", length(mo), " stubbed owners:", length(so)}'

echo
echo "=== native_original_branches ==="
sed 's/\x1b\[[0-9;]*m//g' "$P" | grep -E 'native_original_branches' | head -2

echo
echo "=== derive (read-only) ==="
cd "$W"
python3 -B ios27/derive_prelink_policy.py "$P" 2>&1 | head -30
echo "exit=${PIPESTATUS[0]}"
echo "DERIVE_IPHONE_DONE"
