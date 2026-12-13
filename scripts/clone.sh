#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/clone.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890"
export https_proxy="http://$GW:7890"
export HTTP_PROXY="$http_proxy"
export HTTPS_PROXY="$https_proxy"
export GIT_TERMINAL_PROMPT=0

echo "proxy=$http_proxy"
cd "$HOME" || exit 1
rm -rf mu-silicium
echo "== clone main =="
git clone --depth 1 https://github.com/Project-Silicium/Mu-Silicium.git mu-silicium || { echo CLONE_FAIL; exit 1; }
cd mu-silicium || exit 1
git log --oneline -1
echo "== .gitmodules =="
cat .gitmodules
echo "== submodules =="
git submodule update --init --recursive --depth 1 2>&1 | tail -40
echo "== size =="
du -sh . 2>/dev/null
echo "CLONE_DONE"
