#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/find-msg.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
echo "== exact string =="
grep -rn "Failed to find an operating system" . 2>/dev/null | grep -v "^./Build/" | head -10
echo "== looser =="
grep -rn "operating system" --include=*.c --include=*.h --include=*.uni . 2>/dev/null | grep -v "^./Build/" | head -10
echo "== BDS / BootManager modules =="
find . -path ./Build -prune -o -iname "*BootManager*" -print 2>/dev/null | head -10
echo "== any unixnu mention in repo =="
grep -rln "unixnu\|UniXNU" --include=*.md --include=*.toml --include=*.py . 2>/dev/null | grep -v "^./Build/" | head -10
echo "== DEBUG build artifacts =="
ls -l Build/chenfengPkg/DEBUG_CLANGPDB/FV/SILICIUM_UEFI.fd 2>&1
echo "FIND_DONE"
