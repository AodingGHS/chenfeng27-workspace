#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/stockbase"
exec >"$O/decompress-check.log" 2>&1
echo "check at $(date -Iseconds)"
echo
echo "=== clean Mu build log: Decompress modules ==="
grep -o 'Building \.\.\. [^ ]*\.inf' "$W/build-logs/chenfeng-firstboot/build.log" 2>/dev/null \
  | sed 's/.*\///' | sort -u | grep -iE 'Decompress|Lzma|Tiano|Brotli|UefiDecompress' | head -10
echo "--- any line mentioning gEfiDecompressProtocolGuid provider"
grep -c -i 'Decompress' "$W/build-logs/chenfeng-firstboot/build.log" 2>/dev/null
echo
echo "=== the DSC: Decompress driver included? ==="
grep -n -i 'Decompress\|Lzma' "$W/chenfeng-mu/Platforms/Xiaomi/chenfengPkg/chenfeng.dsc" 2>/dev/null | head -10
echo
echo "=== the DSC component list (all drivers/apps) ==="
grep -n -E '\.inf$|\.inf\s*$' "$W/chenfeng-mu/Platforms/Xiaomi/chenfengPkg/chenfeng.dsc" 2>/dev/null | sed 's/|.*//' | head -40
echo
echo "=== UniXNURamDiskDxe: how it uses the Decompress protocol ==="
grep -n -B 2 -A 10 'gEfiDecompressProtocolGuid' "$HOME/UniXNU/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c" 2>/dev/null | head -30
echo "DECOMPRESS_CHECK_DONE"
