#!/usr/bin/env bash
# P0-6A1: extract the real page function and run the bounded-drain harness.
# An external `timeout` guards the whole run (no infinite loop can hang the test).
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-6a1"
S=/home/sx/chenfeng-local/p06a1.work
M="$S/mu/Mu_Basecore"
LOG="$O/page-host-test.log"
exec >"$LOG" 2>&1
echo "P0-6A1 page host test at $(date -Iseconds)"
echo
echo "=== extract the page function verbatim from Ui.c ==="
python3 - "$S/package/UniXNUPkg/Library/UniXNULib/Ui.c" "$O/page_under_test.inc" <<'PY'
import sys
t = open(sys.argv[1]).read()
start = t.find('#define UNIXNU_DIAG_FORCED_MS')
assert start != -1
open(sys.argv[2], 'w').write('/* extracted verbatim from the firmware Ui.c (P0-6A1) */\n' + t[start:])
print('extracted', len(t) - start, 'bytes')
PY
echo
echo "=== compile ==="
set +e
gcc -O0 -g -DMDEPKG_NDEBUG -fshort-wchar -Wall -Wno-unused-variable -Wno-unused-but-set-variable \
    -I "$M/MdePkg/Include" -I "$M/MdePkg/Include/X64" -I "$O" \
    "$O/page_host_test.c" -o "$O/page_host_test" 2>&1 | head -20
rc=${PIPESTATUS[0]}
echo "compile rc=$rc"
set -e
[ "$rc" -ne 0 ] && { echo "P06A1_PAGE_DONE compile_fail"; exit 0; }
echo
echo "=== run under an external timeout (120 s) ==="
set +e
timeout 120 "$O/page_host_test"
trc=$?
set -e
echo "test rc=$trc"
if [ "$trc" -eq 124 ]; then echo "EXTERNAL TIMEOUT HIT"; fi
echo "P06A1_PAGE_DONE"
