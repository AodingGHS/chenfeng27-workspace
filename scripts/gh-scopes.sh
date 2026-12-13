#!/usr/bin/env bash
export LANG=C.UTF-8
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
echo "=== auth status ==="
"$GH" auth status 2>&1 | head -10
echo
echo "=== token scopes ==="
"$GH" api -i user 2>/dev/null | grep -i '^x-oauth-scopes:' || echo '(header not returned)'
