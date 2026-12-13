#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-layout.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

# run-qemu.py derives WORK from its repo location: WORK = <repo>/.., and expects
# WORK/payload, WORK/package and WORK/run. Our build outputs live in
# ~/UniXNU/out/qemu, so link them into place.
ln -sfn "$HOME/UniXNU/out/qemu/payload" "$HOME/payload"
ln -sfn "$HOME/UniXNU/out/qemu/package" "$HOME/package"
mkdir -p "$HOME/UniXNU/out/qemu/run"
ln -sfn "$HOME/UniXNU/out/qemu/run" "$HOME/run"
ls -ld "$HOME/payload" "$HOME/package" "$HOME/run"
ls -l "$HOME/payload/payload.img" 2>/dev/null
ls "$HOME/package/Build/Out/AARCH64-DEBUG/UniXNU.efi" 2>/dev/null || echo "UniXNU.efi missing"
echo "QEMU_LAYOUT_DONE"
