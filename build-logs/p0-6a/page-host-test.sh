#!/usr/bin/env bash
# P0-6A: extract the real page function from Ui.c and run the host harness.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-6a"
S=/home/sx/chenfeng-local/p06a.work
M="$S/mu/Mu_Basecore"
LOG="$O/page-host-test.log"
exec >"$LOG" 2>&1
echo "page host test at $(date -Iseconds)"
echo
echo "=== extract the page function verbatim from Ui.c ==="
python3 - "$S/package/UniXNUPkg/Library/UniXNULib/Ui.c" "$O/page_under_test.inc" <<'PY'
import sys
src, dst = sys.argv[1], sys.argv[2]
t = open(src).read()
start = t.find('#define UNIXNU_DIAG_FORCED_MS')
assert start != -1
open(dst, 'w').write('/* extracted verbatim from the firmware Ui.c */\n' + t[start:])
print('extracted', len(t) - start, 'bytes from Ui.c')
PY
head -3 "$O/page_under_test.inc"
echo
echo "=== compile (real function + mocks) ==="
set +e
gcc -O0 -g -DMDEPKG_NDEBUG -fshort-wchar -Wall -Wno-unused-variable -Wno-unused-but-set-variable \
    -I "$M/MdePkg/Include" -I "$M/MdePkg/Include/X64" -I "$O" \
    "$O/page_host_test.c" -o "$O/page_host_test" 2>&1 | head -30
rc=${PIPESTATUS[0]}
echo "compile rc=$rc"
set -e
[ "$rc" -ne 0 ] && { echo "PAGE_HOST_DONE compile_fail"; exit 0; }
echo
echo "=== run ==="
"$O/page_host_test"
echo "test rc=$?"
echo "PAGE_HOST_DONE"
