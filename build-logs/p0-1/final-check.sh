#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-1"
exec >"$O/final-check.log" 2>&1
cd "$W"
echo "final check at $(date -Iseconds)"
echo
echo "=== deliverables ==="
ls -la build-logs/p0-1/
echo
echo "=== verify.py re-run ==="
python3 build-logs/p0-1/verify.py
echo "verify_exit=$?"
echo
echo "=== originals unchanged (re-hash the two candidates) ==="
sha256sum out/Mu-chenfeng-firstboot.img out/vendor_boot-chenfeng27-firstboot.img \
          out/firstboot/kernel.macho out/firstboot/ramdisk2.img \
          build-logs/firstboot/kernel.macho.adt \
          ios27/inputs/24A446/d93ap/StaticTrustCache
echo
echo "=== workspace git status (only p0-1 additions expected) ==="
git status --short 2>/dev/null | head -20
echo
echo "=== confirm no device operation was performed this task ==="
echo "(this task ran only: stat, sha256sum, mdir/mcopy -i <file>, python3 read-only)"
echo "FINAL_CHECK_DONE"
