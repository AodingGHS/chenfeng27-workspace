#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/phase2-read.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "===== check_loader_header.py ====="
cat "$W/ios27/check_loader_header.py"
echo
echo "===== loader-header.md ====="
cat "$W/build-logs/sm8635/ios-27.0.1-24A446/loader-header.md"
echo
echo "===== DarwinBoot LoaderInputs.h ====="
cat "$W/chenfeng-handoff/DarwinBootPkg/Driver/LoaderInputs.h" 2>/dev/null | head -120
echo
echo "===== DarwinBoot BootArgs.h ====="
cat "$W/chenfeng-handoff/DarwinBootPkg/Driver/BootArgs.h" 2>/dev/null | head -120
echo "PHASE2_READ_DONE"
