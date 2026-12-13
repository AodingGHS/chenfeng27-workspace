#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/mkimg.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export PIP_INDEX_URL="https://pypi.tuna.tsinghua.edu.cn/simple"

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate
python3 build_uefi.py -d chenfeng 2>&1 | tail -60
echo "MKIMG_RC=${PIPESTATUS[0]}"
echo "== output images =="
ls -la Mu-chenfeng* 2>&1
ls -la Build/chenfengPkg/chenfeng-kernel 2>&1
echo "MKIMG_DONE"
