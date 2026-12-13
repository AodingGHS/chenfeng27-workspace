#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-build2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

REPO="$HOME/UniXNU-qemu"
for pkg in UniXNUPkg DarwinBootPkg; do
  src="$HOME/UniXNU/package/$pkg"
  [ -d "$src" ] && [ ! -e "$REPO/package/$pkg" ] && { ln -s "$src" "$REPO/package/$pkg"; echo "linked $pkg"; }
done
ls "$REPO/package" | head -10

EDK2="$HOME/UniXNU/out/feeds/mu_basecore-89034cbb"
TOOL="$HOME/UniXNU/out/qemu/toolchain"
WORK="$REPO/build/darwinboot-efi"
CONF="$WORK/Conf"
TOOLS="$EDK2/BaseTools"
cd "$WORK" || exit 1
echo "== build =="
env WORKSPACE="$WORK" CONF_PATH="$CONF" EDK_TOOLS_PATH="$TOOLS" PYTHON_COMMAND=python3 \
    PACKAGES_PATH="$REPO/drivers/DarwinBoot:$REPO/package:$EDK2" \
    CLANG_BIN="$TOOL/" \
    PATH="$TOOLS/BinWrappers/PosixLike:$TOOLS/Source/C/bin:$PATH" \
    build -p DarwinBootPkg/DarwinBoot.dsc -a AARCH64 -b DEBUG -t CLANGPDB -n 8 2>&1 | tail -12
ls -l "$WORK/Build/DarwinBoot/DEBUG_CLANGPDB/AARCH64/DarwinBoot.efi" 2>/dev/null
echo "DARWINBOOT_BUILD2_DONE"
