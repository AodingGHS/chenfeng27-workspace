#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/review"
S=/home/sx/chenfeng-local/p06a1.work
mkdir -p "$O"
exec >"$O/fs-code.log" 2>&1
echo "review at $(date -Iseconds)"
echo
echo "=== Volume.c: filename context ==="
grep -n 'UniXNUReadFile\|OpenVolume\|OpenFile\|ReadFile\|SimpleFileSystem\|HandleProtocol\|LocateHandleBuffer' "$S/package/UniXNUPkg/Library/UniXNULib/Volume.c" 2>/dev/null | head -20
echo
echo "=== Volume.c full ==="
cat "$S/package/UniXNUPkg/Library/UniXNULib/Volume.c" 2>/dev/null
echo
echo "=== file list of the library ==="
ls -l "$S/package/UniXNUPkg/Library/UniXNULib/" | head -40
echo "FS_CODE_DONE"
