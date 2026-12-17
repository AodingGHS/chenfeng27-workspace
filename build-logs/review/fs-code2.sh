#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/review"
S=/home/sx/chenfeng-local/p06a1.work
exec >"$O/fs-code2.log" 2>&1
echo "at $(date -Iseconds)"
echo "=== Volume.c lines 110-280 (volume open + read file) ==="
sed -n '110,280p' "$S/package/UniXNUPkg/Library/UniXNULib/Volume.c"
echo
echo "=== which EFI status could the read return UNSUPPORTED? grep ==="
grep -n 'EFI_UNSUPPORTED\|EFI_NOT_FOUND\|EFI_NO_MEDIA\|EFI_DEVICE_ERROR' "$S/package/UniXNUPkg/Library/UniXNULib/"*.c | head -15
echo "FS_CODE2_DONE"
