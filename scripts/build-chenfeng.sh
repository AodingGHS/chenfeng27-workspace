#!/usr/bin/env bash
# 从头复现 chenfeng UEFI 固件 + Android boot 镜像（在 WSL Ubuntu 里跑）
#
# 用法：bash /mnt/e/新建文件夹\ \(2\)/scripts/build-chenfeng.sh
# 依赖（已装好，见 STATUS.md）：git clang lld nasm acpica-tools uuid-dev build-essential
#                              python3-venv device-tree-compiler
#
# 说明：Mu-Silicium 的 GitHub 走 Clash（Windows 侧 127.0.0.1:7890），WSL 用网关地址做代理。
set -euo pipefail
export LANG=C.UTF-8

REPO="${MU_REPO:-$HOME/mu-silicium}"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export HTTP_PROXY="$http_proxy"     HTTPS_PROXY="$https_proxy"
export PIP_INDEX_URL="https://pypi.tuna.tsinghua.edu.cn/simple"

echo "== 1. 仓库 =="
if [ ! -d "$REPO" ]; then
  git clone --depth 1 https://github.com/Project-Silicium/Mu-Silicium.git "$REPO"
  cd "$REPO"
  git submodule update --init --recursive --depth 1
else
  cd "$REPO"
fi

echo "== 2. python 环境 =="
[ -d .venv ] || python3 -m venv .venv
. .venv/bin/activate
pip install -q -r pip-requirements.txt

echo "== 3. chenfengPkg（从 peridotPkg 派生）=="
python3 "/mnt/e/新建文件夹 (2)/scripts/gen_chenfeng_pkg.py" "$REPO"

echo "== 4. 屏蔽 mu_nasm extdep =="
# AArch64 CLANGPDB 不用 nasm；这个 extdep 是 NuGet 包，Linux 上跑 NuGet 需要 mono。
[ -f Mu_Basecore/BaseTools/Bin/nasm_ext_dep.yaml ] && \
  mv Mu_Basecore/BaseTools/Bin/nasm_ext_dep.yaml Mu_Basecore/BaseTools/Bin/nasm_ext_dep.yaml.disabled-for-aarch64

echo "== 5. 编译 =="
python3 build_uefi.py -d chenfeng

echo "== 6. 产物 =="
ls -l Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd Mu-chenfeng.img
