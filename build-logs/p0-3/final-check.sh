#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-3"
exec >"$O/final-check.log" 2>&1
cd "$W"
echo "final check at $(date -Iseconds)"
echo
echo "=== deliverables ==="
ls -la build-logs/p0-3/
echo
echo "=== originals unchanged (key inputs) ==="
sha256sum out/Mu-chenfeng-firstboot.img \
          out/vendor_boot-chenfeng27-firstboot.img \
          out/vendor_boot-chenfeng27-firstboot-stockbase.img \
          out/firstboot/ramdisk2.img
echo
echo "=== the key results in the logs ==="
grep -E '^chunks=|BYTE-IDENTICAL|FAT readback|negative cases' build-logs/p0-3/full-replay.log build-logs/p0-3/negative-tests.log 2>/dev/null | head -10
echo
echo "=== host_replay tool present ==="
ls -l build-logs/p0-3/host_replay
echo "FINAL_CHECK_DONE"
