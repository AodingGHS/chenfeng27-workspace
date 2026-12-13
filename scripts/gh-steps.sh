#!/usr/bin/env bash
export LANG=C.UTF-8
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
R="AodingGHS/UniXNU"
RUN="${1:-49057962431}"
echo "=== steps ==="
"$GH" run view "$RUN" -R "$R" --json jobs \
  --jq '.jobs[] | .name as $j | .steps[] | "\($j) | \(.number) | \(.status) | \(.conclusion // "-") | \(.name)"' 2>&1
