#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/dispatch-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
F="$HOME/UniXNU-fork"

cd "$F"
git add .github/workflows/macos.yml
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "ci: verify the produced kernel's loader layout in place before collecting logs"
git push origin main 2>&1 | tail -1
echo "fork main: $(git ls-remote origin refs/heads/main | cut -f1)"

"$GH" workflow run "macOS build" -R AodingGHS/UniXNU \
  -f device_repository=AodingGHS/UniXNU-chenfeng27 \
  -f device_ref=main \
  -f defconfig=chenfeng27_defconfig \
  -f steps=kernel \
  -f xcode=26.6 2>&1 | tail -1
sleep 12
"$GH" run list -R AodingGHS/UniXNU --limit 1 --json databaseId,status,displayTitle \
  --jq '.[] | "\(.databaseId)  \(.status)  \(.displayTitle)"'
echo "DISPATCH_VERIFY_DONE"
