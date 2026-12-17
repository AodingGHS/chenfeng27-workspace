#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/review"
S=/home/sx/chenfeng-local/p06a1.work
exec >"$O/fv-check.log" 2>&1
echo "at $(date -Iseconds)"
echo "=== EnglishDxe / UnicodeCollation / FvSimpleFileSystem in the FDF includes ==="
grep -n -iE 'EnglishDxe|UnicodeCollation|FvSimpleFileSystem|DiskIo|Partition|FatPkg' "$S/mu/Platforms/Xiaomi/chenfengPkg/Include/DXE.inc" "$S/mu/Platforms/Xiaomi/chenfengPkg/Include/APRIORI.inc" 2>/dev/null
echo
echo "=== in the build log (built modules) ==="
grep -o 'Building \.\.\. [^ ]*\.inf' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null | sed 's/.*\///' | sort -u | grep -iE 'English|Collation|FvSimple|DiskIo|Partition|Fat|UniXNU' | head -20
echo
echo "=== FFS entries in the FD for English/Collation (from GenFfs/build) ==="
grep -iE 'English|Collation' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null | head -5
echo
echo "=== the 16 MiB baseline FAT (for comparison) ==="
ls -l "$W/out/"*16m* "$W/out/firstboot/"* 2>/dev/null | head -10
for f in "$W/out/firstboot/"*.img; do
  [ -f "$f" ] && echo "--- $f $(stat -c%s "$f")" && python3 - "$f" <<'PY'
import struct, sys
try:
    d = open(sys.argv[1], 'rb').read(64)
    spc = d[13]; tot32 = struct.unpack_from('<I', d, 32)[0]; tot16 = struct.unpack_from('<H', d, 19)[0]
    spf32 = struct.unpack_from('<I', d, 36)[0]; spf16 = struct.unpack_from('<H', d, 22)[0]
    rsv = struct.unpack_from('<H', d, 14)[0]; nf = d[16]
    total = tot32 or tot16; spf = spf32 or spf16
    print('  SPC=%d Tot=%d SPF=%d Rsv=%d Nfat=%d' % (spc, total, spf, rsv, nf))
except Exception as e:
    print('  not a FAT image:', e)
PY
done
echo "FV_CHECK_DONE"
