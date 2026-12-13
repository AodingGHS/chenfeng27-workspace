#!/usr/bin/env bash
# Keep stdin open so gh can finish the device-code polling. gh reads the proxy from the
# HTTPS_PROXY environment, not from git's http.proxy.
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/gh-login.log"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890"
export HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
unset NO_PROXY no_proxy
cd "$HOME" || exit 1
: > "$LOG"
sleep 900 | "$HOME/.local/bin/gh" auth login --hostname github.com --git-protocol https --web >"$LOG" 2>&1
echo "gh login rc=$?" >>"$LOG"
