#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/sec-state.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

S="$HOME/mu-silicium/Silicon/Silicium/SiliciumPkg/Sec"
echo "== ModuleEntryPoint.S =="
grep -n "SPSel\|gSecEntryArg0\|SecCleanInvalidate\|str   x0" "$S/AArch64/ModuleEntryPoint.S"
echo "== Helper.S =="
grep -n "SecCleanInvalidateDataCacheAll" "$S/AArch64/Helper.S"
echo "== Sec.c =="
grep -n "gSecEntryArg0\|BuildGuidDataHob\|gSiliciumEntryArgHobGuid" "$S/Sec.c"
echo "== Sec.inf =="
grep -n "gSiliciumEntryArgHobGuid" "$S/Sec.inf"
echo "== dec =="
grep -n "gSiliciumEntryArgHobGuid" "$HOME/mu-silicium/Silicon/Silicium/SiliciumPkg/SiliciumPkg.dec"
echo "SEC_STATE_DONE"
