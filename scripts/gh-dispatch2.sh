#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/gh-dispatch2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
R="AodingGHS/UniXNU"
echo "=== dispatch run 2 ==="
"$GH" workflow run "macOS build" -R "$R" \
  -f device_repository=AodingGHS/UniXNU-chenfeng27-probe \
  -f device_ref=main \
  -f defconfig=chenfeng27_defconfig \
  -f steps=kernel \
  -f xcode=26.6 2>&1 | tail -3
sleep 15
"$GH" run list -R "$R" --limit 3 --json databaseId,status,event,createdAt \
  --jq '.[] | "\(.databaseId) \(.status) \(.event) \(.createdAt)"' 2>&1
echo "GH_DISPATCH2_DONE"
