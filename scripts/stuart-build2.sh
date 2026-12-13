#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/stuart-build2.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890" HTTP_PROXY="$http_proxy" HTTPS_PROXY="$https_proxy"
export PIP_INDEX_URL="https://pypi.tuna.tsinghua.edu.cn/simple"
export GIT_TERMINAL_PROMPT=0

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate

# mu_nasm is a NuGet extdep that needs mono; AArch64 CLANGPDB never invokes nasm.
# Park the descriptor (revert with: git -C Mu_Basecore checkout -- BaseTools/Bin/nasm_ext_dep.yaml)
if [ -f Mu_Basecore/BaseTools/Bin/nasm_ext_dep.yaml ]; then
  mv Mu_Basecore/BaseTools/Bin/nasm_ext_dep.yaml Mu_Basecore/BaseTools/Bin/nasm_ext_dep.yaml.disabled-for-aarch64
  echo "parked nasm extdep"
fi

echo "== stuart_update =="
python3 Platforms/Xiaomi/chenfengPkg/DeviceBuild.py --update 2>&1 | tail -15
echo "UPDATE_RC=${PIPESTATUS[0]}"

echo "== stuart_build =="
python3 Platforms/Xiaomi/chenfengPkg/DeviceBuild.py \
  TARGET=RELEASE ENABLE_SECUREBOOT=0 \
  FD_BASE=0xa7100000 FD_SIZE=0x300000 FD_BLOCKS=0x300 DEVICE_MODEL=0 2>&1 | tail -200
echo "BUILD_RC=${PIPESTATUS[0]}"

echo "== artifacts =="
ls -la Build/chenfengPkg/RELEASE_CLANGPDB/FV/ 2>&1 | head
echo "BUILD_DONE"
