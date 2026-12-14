#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/redispatch-verify2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
cd "$W/device-repos/UniXNU-chenfeng27"
git add scripts/verify-loader/run.sh
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "verify-loader: split the compiler invocation so 'xcrun clang++' is not one command name"
git push origin main 2>&1 | tail -1
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"

"$GH" workflow run "macOS build" -R AodingGHS/UniXNU \
  -f device_repository=AodingGHS/UniXNU-chenfeng27 \
  -f device_ref=main \
  -f defconfig=chenfeng27_defconfig \
  -f steps=kernel \
  -f xcode=26.6 2>&1 | tail -1
sleep 12
"$GH" run list -R AodingGHS/UniXNU --limit 1 --json databaseId,status,displayTitle \
  --jq '.[] | "\(.databaseId)  \(.status)  \(.displayTitle)"'
echo "REDISPATCH_VERIFY2_DONE"
