#!/usr/bin/env bash
# P0-4: host test of the pure formatter against the same header the firmware uses.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
M=/home/sx/chenfeng-local/p04diag/mu/Mu_Basecore
LOG="$O/host-test.log"
exec >"$LOG" 2>&1
echo "host test at $(date -Iseconds)"
echo
echo "=== compile the formatter + the test ==="
gcc -O2 -g -DMDEPKG_NDEBUG -fshort-wchar \
    -I "$M/MdePkg/Include" -I "$M/MdePkg/Include/X64" -I "$O/hostinc" \
    "$O/Diag.c" "$O/test_format.c" -o "$O/test_format" 2>&1 | head -20
rc=${PIPESTATUS[0]}
echo "compile rc=$rc"
[ "$rc" -ne 0 ] && exit "$rc"
echo
echo "=== run ==="
"$O/test_format"
echo "test rc=$?"
echo "HOST_TEST_DONE"
