#!/usr/bin/env bash
export LANG=C.UTF-8
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
echo "=== cancel the stale run (dispatched before the test fix) ==="
"$GH" run cancel 49057919476 -R AodingGHS/UniXNU 2>&1 | head -3
sleep 5
echo "=== runs ==="
"$GH" run list -R AodingGHS/UniXNU --limit 3 \
  --json databaseId,status,conclusion --jq '.[] | "\(.databaseId)  \(.status)  \(.conclusion // "-")"'
