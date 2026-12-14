#!/usr/bin/env bash
# P0-6A1: formatter test (reused from P0-6A) against the p06a1 tree, build id 60602.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-6a1"
S=/home/sx/chenfeng-local/p06a1.work
M="$S/mu/Mu_Basecore"
LOG="$O/formatter-test.log"
exec >"$LOG" 2>&1
echo "formatter test at $(date -Iseconds)"
echo
mkdir -p "$O/fmtinc/Protocol"
cp -f "$S/package/UniXNUPkg/Include/Protocol/UniXNUDiag.h" "$O/fmtinc/Protocol/UniXNUDiag.h"
cp -f "$W/build-logs/p0-6a/test_format2.c" "$O/test_format2.c"
python3 - "$O/test_format2.c" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
t = t.replace('t.BuildId = 60601;', 't.BuildId = 60602;')
t = t.replace('P0-6A formatter boundary test', 'P0-6A1 formatter boundary test')
open(p, 'w').write(t)
print('test updated to build 60602')
PY
echo
echo "=== compile + run ==="
set +e
gcc -O2 -g -DMDEPKG_NDEBUG -fshort-wchar -Wall \
    -I "$M/MdePkg/Include" -I "$M/MdePkg/Include/X64" -I "$O/fmtinc" \
    "$S/package/UniXNUPkg/Library/UniXNULib/DiagFormat.c" "$O/test_format2.c" \
    -o "$O/test_format2" 2>&1 | head -12
rc=${PIPESTATUS[0]}
echo "compile rc=$rc"
set -e
if [ "$rc" -eq 0 ]; then
  timeout 30 "$O/test_format2"
  echo "test rc=$?"
fi
echo "FORMATTER_TEST_DONE"
