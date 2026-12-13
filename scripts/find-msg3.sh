#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/find-msg3.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
echo "== binary-safe search (whole tree, skip Build + openssl) =="
grep -ral "Failed to find an operating system" . 2>/dev/null | grep -v "^./Build/" | grep -v openssl | head -10
echo "== same search inside the built FD =="
grep -c "Failed to find an operating system" Build/chenfengPkg/RELEASE_CLANGPDB/FV/FVMAIN.Fv 2>/dev/null
echo "== which module? search Ffs dir for the string =="
grep -ral "Failed to find an operating system" Build/chenfengPkg/RELEASE_CLANGPDB/FV/Ffs 2>/dev/null | head -5
echo "== modules in the FV that look like boot manager =="
ls Build/chenfengPkg/RELEASE_CLANGPDB/FV/Ffs | grep -i -E "bds|boot|bpm|polic" | head -20
echo "FIND3_DONE"
