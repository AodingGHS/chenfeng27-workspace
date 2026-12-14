#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/private-push2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
F="$HOME/UniXNU-fork"

cd "$F"
echo "=== shallow? ==="
git rev-parse --is-shallow-repository
echo "=== commit count ==="
git rev-list --count HEAD 2>/dev/null || echo "?"
echo
echo "=== unshallow from origin ==="
git fetch --unshallow origin 2>&1 | tail -3 || echo "unshallow failed"
echo "shallow after: $(git rev-parse --is-shallow-repository)"
echo "commit count after: $(git rev-list --count HEAD)"
echo
echo "=== push to the private repo ==="
git push -u private-build HEAD:main 2>&1 | tail -3
echo "private main: $(git ls-remote private-build refs/heads/main | cut -f1)"
echo "PRIVATE_PUSH2_DONE"
