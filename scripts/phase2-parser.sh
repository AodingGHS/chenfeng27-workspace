#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/phase2-parser.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "===== DarwinBoot.c ParseKernelHeader ====="
awk '/^STATIC$/ {p=1} p && /ParseKernelHeader/{f=1} f{print NR": "$0} f && /^}/ && NR>0 {c++} c>=1 && /^}/{exit}' "$W/chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c" 2>/dev/null | head -80
echo
echo "----- fallback: grep function bodies -----"
grep -n 'ParseKernelHeader\|ParseKernel\b\|PlaceImage' "$W/chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c" 2>/dev/null | head
echo
echo "===== loader_header_host.cpp (full) ====="
cat "$W/ios27/loader_header_host.cpp" 2>/dev/null
echo "PHASE2_PARSER_DONE"
