#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/stuart-setup.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890" HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export PIP_INDEX_URL="https://pypi.tuna.tsinghua.edu.cn/simple"
export GIT_TERMINAL_PROMPT=0

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate
python -V
echo "== stuart_setup =="
python3 Platforms/Xiaomi/chenfengPkg/DeviceBuild.py --setup 2>&1 | tail -60
echo "SETUP_RC=$?"
