#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ramfb-build.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

REPO="$HOME/UniXNU-qemu"
EDK2="$HOME/UniXNU/out/feeds/mu_basecore-89034cbb"
TOOL="$HOME/UniXNU/out/qemu/toolchain"
WORK="$REPO/build/qemu-ramfb-efi"
CONF="$WORK/Conf"
TOOLS="$EDK2/BaseTools"
mkdir -p "$CONF"
for n in target tools_def build_rule; do [ -f "$CONF/$n.txt" ] || cp "$TOOLS/Conf/$n.template" "$CONF/$n.txt"; done
cd "$WORK" || exit 1
env WORKSPACE="$WORK" CONF_PATH="$CONF" EDK_TOOLS_PATH="$TOOLS" PYTHON_COMMAND=python3 \
    PACKAGES_PATH="$REPO/package:$REPO/drivers/DarwinBoot:$EDK2" \
    CLANG_BIN="$TOOL/" \
    PATH="$TOOLS/BinWrappers/PosixLike:$TOOLS/Source/C/bin:$PATH" \
    build -p QemuRamfbPkg/QemuRamfbPkg.dsc -a AARCH64 -b DEBUG -t CLANGPDB -n 8 2>&1 | tail -15
echo "RAMFB_BUILD_DONE"
