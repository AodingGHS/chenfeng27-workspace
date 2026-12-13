#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-deps.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890" GIT_TERMINAL_PROMPT=0
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"

FEED="$HOME/UniXNU/out/feeds/mu_basecore-89034cbb"
echo "== initialise the MdePkg submodules =="
if [ -d "$FEED" ]; then
  cd "$FEED" || exit 1
  timeout 600 git submodule update --init --depth 1 MdePkg/Library/BaseFdtLib/libfdt \
    MdePkg/Library/MipiSysTLib/mipisyst BaseTools/Source/C/BrotliCompress/brotli 2>&1 | tail -8
  echo "submodule rc=$?"
else
  echo "feed dir missing: $FEED"
fi

cd "$HOME/UniXNU" || exit 1
echo "=== build package $(date) ==="
./unixnu build package -D "$HOME/UniXNU-qemu" -j 16 > /tmp/qemu-package2.log 2>&1
echo "package rc=$?"
tail -8 /tmp/qemu-package2.log
echo "QEMU_DEPS_DONE $(date)"
