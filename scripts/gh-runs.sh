#!/usr/bin/env bash
export LANG=C.UTF-8
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
"$HOME/.local/bin/gh" run list -R AodingGHS/UniXNU --limit 5 \
  --json databaseId,status,conclusion,createdAt \
  --jq '.[] | "\(.databaseId)  \(.status)  \(.conclusion // "-")  \(.createdAt)"'
