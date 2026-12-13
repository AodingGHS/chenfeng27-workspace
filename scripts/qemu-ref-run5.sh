#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-ref-run5.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

REPO="$HOME/UniXNU-qemu"
WORK="$REPO/build/darwinboot-efi"
[ -e "$WORK/Build" ] || ln -s "$WORK/build" "$WORK/Build"
ls -l "$WORK/Build/DarwinBoot/DEBUG_CLANGPDB/AARCH64/DarwinBoot.efi" 2>/dev/null || echo "efi not found via Build/"
ls -l "$WORK/build/DarwinBoot/DEBUG_CLANGPDB/AARCH64/DarwinBoot.efi" 2>/dev/null || echo "efi not found via build/"

rm -f "$HOME/toolchain"; ln -s "$HOME/UniXNU/out/qemu/toolchain" "$HOME/toolchain"
export UNIXNU_EDK2="$HOME/UniXNU/out/feeds/mu_basecore-89034cbb"
cd "$HOME/UniXNU/out/qemu/tree" || exit 1
echo "=== run-qemu $(date) ==="
timeout 260 python3 "$HOME/UniXNU-qemu/scripts/run-qemu.py" --seconds 100 2>&1 | tail -15
echo "rc=$?"
RUN=$(ls -dt "$HOME/UniXNU/out/qemu/run/"*/ 2>/dev/null | head -1)
echo "run dir: $RUN"
ls -l "$RUN" 2>/dev/null | head -12
echo "== serial tail =="
tail -70 "$RUN/serial.log" 2>/dev/null | tr -d '\000'
echo "QEMU_REF_RUN5_DONE $(date)"
