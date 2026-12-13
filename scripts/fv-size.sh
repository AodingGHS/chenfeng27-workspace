#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/fv-size.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/mu-silicium" || exit 1
echo "== FV dir =="
ls -la Build/chenfengPkg/RELEASE_CLANGPDB/FV/ 2>/dev/null | head -15
echo "== GenFv error context from BUILDLOG =="
grep -n -B5 -A10 "GenFv" Build/BUILDLOG_chenfengPkg.txt 2>/dev/null | tail -40
echo "== FD map / sizes in the report =="
grep -rn "FD_SIZE\|FD_BLOCKS\|PcdFdSize" Build/chenfengPkg/RELEASE_CLANGPDB/BUILD_REPORT.TXT 2>/dev/null | head -6
echo "FV_SIZE_DONE"
