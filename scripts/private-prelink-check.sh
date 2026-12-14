#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/private-prelink-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
A="$W/build-logs/ci-private/artifacts"
P="$A/unixnu-chenfeng27-logs-1/prelink.log"
echo "=== prelink.log wrote / kernel lines ==="
sed 's/\x1b\[[0-9;]*m//g' "$P" | grep -E 'wrote|kernel:' | head -3
echo
echo "=== site count ==="
sed 's/\x1b\[[0-9;]*m//g' "$P" | awk -F'\t' '/^(missing|stubbed)/{c++} END{print "sites:", c}'
echo
echo "=== loader-header-verify.log ==="
cat "$A/unixnu-chenfeng27-logs-1/loader-header-verify.log"
echo
echo "=== display build (49169521078) comparison ==="
D="$W/build-logs/ci-macos/artifacts/unixnu-chenfeng27-logs-1/loader-header-verify.log"
[ -f "$D" ] && cat "$D" | head -6
echo "PRIVATE_PRELINK_CHECK_DONE"
