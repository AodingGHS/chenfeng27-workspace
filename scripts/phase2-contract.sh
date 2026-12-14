#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/phase2-contract.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "===== LoaderInputs.h (full) ====="
cat "$W/chenfeng-handoff/DarwinBootPkg/Driver/LoaderInputs.h" 2>/dev/null
echo
echo "===== BootArgs.h (full) ====="
cat "$W/chenfeng-handoff/DarwinBootPkg/Driver/BootArgs.h" 2>/dev/null
echo
echo "===== loader_header_host.cpp (first 120) ====="
sed -n '1,120p' "$W/ios27/loader_header_host.cpp" 2>/dev/null
echo
echo "===== DarwinBoot.c ParseKernelHeader region ====="
grep -n -A 40 'ParseKernelHeader' "$W/chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c" 2>/dev/null | head -60
echo "PHASE2_CONTRACT_DONE"
