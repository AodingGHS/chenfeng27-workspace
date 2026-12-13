#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/gh-dispatch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
R="AodingGHS/UniXNU"

echo "=== dispatch macOS build ==="
"$GH" workflow run "macOS build" -R "$R" \
  -f device_repository=AodingGHS/UniXNU-chenfeng27-probe \
  -f device_ref=main \
  -f defconfig=chenfeng27_defconfig \
  -f steps=kernel \
  -f xcode=26.6 2>&1 | tail -5
echo "dispatch rc=$?"
sleep 12
echo
echo "=== runs ==="
"$GH" run list -R "$R" --limit 5 2>&1
echo
echo "=== latest run detail ==="
"$GH" run list -R "$R" --limit 1 --json databaseId,status,conclusion,displayTitle,createdAt \
  --jq '.[0] | "\(.databaseId) \(.status) \(.conclusion // "-") \(.displayTitle) \(.createdAt)"' 2>&1
echo "GH_DISPATCH_DONE"
