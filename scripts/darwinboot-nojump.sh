#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-nojump.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/UniXNU/drivers/DarwinBoot"
echo "=== git state of the DarwinBoot submodule ==="
git -C "$D" status --porcelain | head
echo
echo "=== diff of DarwinBoot.c (working tree vs HEAD) ==="
git -C "$D" diff -- DarwinBootPkg/Driver/DarwinBoot.c | head -80
echo
echo "=== DarwinEnter call sites in the working tree ==="
grep -n "DarwinEnter\|DARWINBOOT_NOJUMP\|CpuDeadLoop" $D/DarwinBootPkg/Driver/DarwinBoot.c | head -20
echo "DARWINBOOT_NOJUMP_DONE"
