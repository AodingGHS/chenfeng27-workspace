#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/re-dispatch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"

echo "=== any active runs? ==="
"$GH" run list -R AodingGHS/UniXNU --status in_progress --status queued --limit 5 \
  --json databaseId,status 2>&1 | head
echo
echo "=== concurrency config in macos.yml ==="
grep -n -A 4 'concurrency' "$HOME/UniXNU-fork/.github/workflows/macos.yml" 2>&1 || echo "no concurrency block"

echo
echo "=== dispatch the target build (post-fix) ==="
"$GH" workflow run "macOS build" -R AodingGHS/UniXNU \
  -f device_repository=AodingGHS/UniXNU-chenfeng27 \
  -f device_ref=main \
  -f defconfig=chenfeng27_defconfig \
  -f steps=kernel \
  -f xcode=26.6 2>&1 | tail -1
sleep 15
"$GH" run list -R AodingGHS/UniXNU --limit 3 --json databaseId,status,displayTitle \
  --jq '.[] | "\(.databaseId)  \(.status)  \(.displayTitle)"'
echo "RE_DISPATCH_DONE"
