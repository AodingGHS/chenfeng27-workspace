#!/usr/bin/env bash
# P0-6A: formatter boundary test against the real DiagFormat.c from the p06a tree.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-6a"
S=/home/sx/chenfeng-local/p06a.work
M="$S/mu/Mu_Basecore"
LOG="$O/formatter-test.log"
exec >"$LOG" 2>&1
echo "formatter test at $(date -Iseconds)"
echo
echo "=== copy the real formatter + header into an include dir ==="
mkdir -p "$O/fmtinc/Protocol"
cp -f "$S/package/UniXNUPkg/Include/Protocol/UniXNUDiag.h" "$O/fmtinc/Protocol/UniXNUDiag.h"
sha256sum "$O/fmtinc/Protocol/UniXNUDiag.h" "$S/package/UniXNUPkg/Library/UniXNULib/DiagFormat.c"
echo
echo "=== compile ==="
set +e
gcc -O2 -g -DMDEPKG_NDEBUG -fshort-wchar -Wall \
    -I "$M/MdePkg/Include" -I "$M/MdePkg/Include/X64" -I "$O/fmtinc" \
    "$S/package/UniXNUPkg/Library/UniXNULib/DiagFormat.c" "$O/test_format2.c" \
    -o "$O/test_format2" 2>&1 | head -20
rc=${PIPESTATUS[0]}
echo "compile rc=$rc"
set -e
[ "$rc" -ne 0 ] && { echo "FORMATTER_TEST_DONE compile_fail"; exit 0; }
echo
echo "=== run ==="
"$O/test_format2"
echo "test rc=$?"
echo "FORMATTER_TEST_DONE"
