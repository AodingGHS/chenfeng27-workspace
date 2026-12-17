#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/push/darwinboot-check.log"
exec >"$LOG" 2>&1
echo "at $(date -Iseconds)"
cd /home/sx/UniXNU/drivers/DarwinBoot
echo "=== submodule dirty diff ==="
git diff --stat 2>/dev/null
git diff 2>/dev/null | head -60
echo
echo "=== is there an AodingGHS/DarwinBoot fork? ==="
timeout 30 git ls-remote --heads https://github.com/AodingGHS/DarwinBoot.git 2>&1 | head -5
echo "rc=$?"
echo "DARWINBOOT_CHECK_DONE"
