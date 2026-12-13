#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ghproxy-find.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
echo "=== files mentioning gh-proxy ==="
grep -rln 'gh-proxy' /home/sx/UniXNU 2>/dev/null | grep -v '/out/' | head -8
echo
echo "=== git config with the mirror ==="
git config --global --list 2>/dev/null | grep -i -E 'proxy|insteadof' | head -8
echo
echo "=== is the mirror still 429? ==="
GW=$(ip route | awk '/^default/ {print $3; exit}')
export https_proxy="http://$GW:7890" http_proxy="http://$GW:7890"
timeout 25 git ls-remote https://github.com/llvm/llvm-project HEAD 2>&1 | head -2
echo "GH_PROXY_FIND_DONE"
