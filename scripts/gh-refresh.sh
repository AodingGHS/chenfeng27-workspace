#!/usr/bin/env bash
# Add the workflow scope. gh needs stdin open while it polls the device flow, and the GitHub API
# needs the proxy from the environment (gh does not read git's http.proxy).
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/gh-refresh.log"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890"
export HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
unset NO_PROXY no_proxy
cd "$HOME" || exit 1
: > "$LOG"
sleep 900 | "$HOME/.local/bin/gh" auth refresh -h github.com -s workflow >"$LOG" 2>&1
echo "gh refresh rc=$?" >>"$LOG"
