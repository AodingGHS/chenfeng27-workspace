#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/handoff-docs.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== docs mention of DAEE82E6 (odin) =="
grep -n -B6 -A12 "DAEE82E6" docs/zh/devices/odin-3364789753.md | head -60
echo
echo "== DarwinBoot.c usage =="
grep -n -B8 -A12 "DAEE82E6" drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c | head -40
echo "HANDOFF_DOCS_DONE"
