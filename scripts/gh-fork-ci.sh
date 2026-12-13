#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/gh-fork-ci.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"

echo "=== fork UniXNU/UniXNU ==="
"$GH" repo fork UniXNU/UniXNU --clone=false 2>&1 | tail -5
echo "fork rc=$?"
echo
echo "=== repo view ==="
"$GH" repo view AodingGHS/UniXNU --json name,defaultBranchRef,visibility --jq '.name + " " + .visibility + " " + .defaultBranchRef.name' 2>&1
echo
echo "=== enable actions on the fork ==="
"$GH" api -X PUT repos/AodingGHS/UniXNU/actions/permissions -F enabled=true -f allowed_actions=all 2>&1 | head -5
echo "enable rc=$?"
"$GH" api repos/AodingGHS/UniXNU/actions/permissions 2>&1 | head -5
echo
echo "=== workflows on the fork ==="
"$GH" workflow list -R AodingGHS/UniXNU 2>&1 | head -10
echo "GH_FORK_CI_DONE"
