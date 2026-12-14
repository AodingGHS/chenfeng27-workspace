#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-2"
exec >"$O/final-check.log" 2>&1
cd "$W"
echo "final check at $(date -Iseconds)"
echo
echo "=== deliverables ==="
ls -la build-logs/p0-2/ | head -25
echo
echo "=== verify.py re-run ==="
python3 build-logs/p0-2/verify.py | tail -4
echo "verify_exit=$?"
echo
echo "=== report must not contain the device serial / private paths ==="
grep -c '<device-serial>' build-logs/p0-2/REPORT.md 2>/dev/null || true
echo "(<device-serial> count above must be 0)"
echo
echo "=== originals unchanged ==="
sha256sum out/Mu-chenfeng-diag.img out/vendor_boot-chenfeng.img out/chenfeng-payload.img out/vendor_boot.img
echo
echo "=== confirm no device operation in this task (scripts only read) ==="
grep -rn 'fastboot\|adb ' build-logs/p0-2/*.sh 2>/dev/null | grep -v '^\s*#' | head -5 || echo "no fastboot/adb invocations in the p0-2 scripts"
echo "FINAL_CHECK_DONE"
