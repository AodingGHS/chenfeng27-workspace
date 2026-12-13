#!/usr/bin/env bash
# Dispatch the macOS build for an arbitrary device repository.
#   bash scripts/gh-dispatch-device.sh <owner/repo> [device_ref] [defconfig] [steps]
export LANG=C.UTF-8
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
R="AodingGHS/UniXNU"
DEVICE="${1:?usage: gh-dispatch-device.sh <owner/repo> [ref] [defconfig] [steps]}"
REF="${2:-main}"
DEFCONFIG="${3:-chenfeng27_defconfig}"
STEPS="${4:-kernel}"
"$GH" workflow run "macOS build" -R "$R" \
  -f device_repository="$DEVICE" \
  -f device_ref="$REF" \
  -f defconfig="$DEFCONFIG" \
  -f steps="$STEPS" \
  -f xcode=26.6 2>&1 | tail -3
sleep 12
"$GH" run list -R "$R" --limit 2 --json databaseId,status,displayTitle \
  --jq '.[] | "\(.databaseId)  \(.status)  \(.displayTitle)"'
