#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/img4-chip.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "== img4 chip identity references =="
grep -rn "img4_chip\|chip-rev\|chip-id\|cpid" "$X/libkern" "$X/bsd" "$X/pexpert" "$X/osfmk" --include=*.c --include=*.cpp --include=*.h 2>/dev/null | head -20
echo
echo "== who calls img4_ APIs at all =="
grep -rn "img4_" "$X/bsd" "$X/libkern" --include=*.c --include=*.cpp 2>/dev/null | head -20
echo "IMG4_CHIP_DONE"
