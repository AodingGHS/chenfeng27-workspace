#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-2"
exec >"$O/citations.log" 2>&1
echo "citations at $(date -Iseconds)"
echo
echo "=== payload-build16.log (16 MiB FAT16 payload) ==="
grep -n '16 MiB payload\|FAT16\|repack\|chenfeng-payload\|ramdisk 16777216\|file 17924096' "$W/build-logs/payload-build16.log" 2>/dev/null
echo
echo "=== payload-verify.log (NOTE: 8 MiB/FAT12 era) ==="
grep -n 'FAT12\|FAT16\|8 MiB\|8388608\|config inside' "$W/build-logs/payload-verify.log" 2>/dev/null
echo
echo "=== uefi-diag-build.log (historical Mu) ==="
grep -n 'Mu-chenfeng-diag\|fd4ee9f6' "$W/build-logs/uefi-diag-build.log" 2>/dev/null
echo
echo "=== run/uefi-diag.log (historical modules + packages) ==="
grep -n 'UniXNURamDiskDxe\|UniXNU.inf\|DARWINBOOT: command line\|initrd' "$W/build-logs/run/uefi-diag.log" 2>/dev/null | head -8
echo
echo "=== chenfeng-firstboot/build.log (clean Mu) ==="
grep -n 'PROGRESS - Success\|Mu-chenfeng-firstboot.img\|DarwinBoot.inf\|UniXNURamDiskDxe.inf' "$W/build-logs/chenfeng-firstboot/build.log" 2>/dev/null | head -8
echo
echo "=== the DarwinBoot.c diff hunks (line refs) ==="
head -6 "$O/darwinboot-diff.log" 2>/dev/null
echo "CITATIONS_DONE"
