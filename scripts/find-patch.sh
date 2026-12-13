#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/find-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== patches dir =="
ls patches | head -40
echo
echo "== patches mentioning HOB / FDT handoff / entry arg =="
grep -rln "DAEE82E6\|EntryArg\|entry argument\|initrd" patches 2>/dev/null | head -20
echo
echo "== any file in UniXNU mentioning DAEE82E6 =="
grep -rln "DAEE82E6" . 2>/dev/null | grep -v "^./.git" | head -10
echo "FIND_PATCH_DONE"
