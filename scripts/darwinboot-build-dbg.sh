#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-build-dbg.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

REPO="$HOME/UniXNU-qemu"
EDK2="$HOME/UniXNU/out/feeds/mu_basecore-89034cbb"
TOOL="$HOME/UniXNU/out/qemu/toolchain"
WORK="$REPO/build/darwinboot-efi"
CONF="$WORK/Conf"
TOOLS="$EDK2/BaseTools"
mkdir -p "$CONF"
for n in target tools_def build_rule; do [ -f "$CONF/$n.txt" ] || cp "$TOOLS/Conf/$n.template" "$CONF/$n.txt"; done

echo "== edk2 build with visible output =="
cd "$WORK" || exit 1
env WORKSPACE="$WORK" CONF_PATH="$CONF" EDK_TOOLS_PATH="$TOOLS" PYTHON_COMMAND=python3 \
    PACKAGES_PATH="$REPO/drivers/DarwinBoot:$REPO/package:$EDK2" \
    CLANG_BIN="$TOOL/" \
    PATH="$TOOLS/BinWrappers/PosixLike:$TOOLS/Source/C/bin:$PATH" \
    build -p DarwinBootPkg/DarwinBoot.dsc -a AARCH64 -b DEBUG -t CLANGPDB -n 8 2>&1 | tail -25
echo "rc=$?"
echo "DARWINBOOT_BUILD_DBG_DONE"
