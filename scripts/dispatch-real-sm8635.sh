#!/usr/bin/env bash
export LANG=C.UTF-8
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
echo "=== previous run (WaLymT pin) ==="
"$GH" run view 49111005452 -R AodingGHS/UniXNU --json status,conclusion,url \
  --jq '.status + "  " + (.conclusion // "-") + "  " + .url' 2>&1
echo
echo "=== dispatch with the published SM8635 hardware description ==="
"$GH" workflow run "macOS build" -R AodingGHS/UniXNU \
  -f device_repository=AodingGHS/UniXNU-chenfeng27 \
  -f device_ref=main \
  -f defconfig=chenfeng27_defconfig \
  -f steps=kernel \
  -f xcode=26.6 2>&1 | tail -2
sleep 12
"$GH" run list -R AodingGHS/UniXNU --limit 2 --json databaseId,status,displayTitle \
  --jq '.[] | "\(.databaseId)  \(.status)  \(.displayTitle)"'
