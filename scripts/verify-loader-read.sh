#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/verify-loader-read.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
DRV="$W/chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c"
echo "=== DarwinBoot.c includes (first 30 lines) ==="
sed -n '1,30p' "$DRV"
echo
echo "=== headers in the Driver dir ==="
ls -1 "$W/chenfeng-handoff/DarwinBootPkg/Driver/"*.h 2>/dev/null
echo
echo "=== struct KERNEL/SEGMENT/LAYOUT + WINDOW_SIZE definitions ==="
grep -n 'typedef struct\|KERNEL\|SEGMENT\|LAYOUT\|MAX_SEGMENTS\|WINDOW_SIZE\|SIZE_256MB\|SIZE_2MB\|BLOCK_SIZE' "$DRV" | head -30
echo
echo "=== cut markers used by check_loader_header.py ==="
grep -n 'define WINDOW_SIZE\|STATIC EFI_HANDLE\|STATIC UINT32 U32\|STATIC$' "$DRV" | head -10
echo "VERIFY_LOADER_READ_DONE"
