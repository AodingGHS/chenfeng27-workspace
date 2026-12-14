#!/usr/bin/env bash
# fix the DiagFormat.c include path (the firmware uses <Protocol/...>) + host test include layout
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
python3 - "$S/package/UniXNUPkg/Library/UniXNULib/DiagFormat.c" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
t = t.replace('#include "UniXNUDiag.h"', '#include <Protocol/UniXNUDiag.h>')
open(p, 'w').write(t)
print('DiagFormat.c include fixed')
PY
# host-test include layout: hostinc/Protocol/UniXNUDiag.h
mkdir -p "$O/hostinc/Protocol"
cp -f "$O/UniXNUDiag.h" "$O/hostinc/Protocol/UniXNUDiag.h"
python3 - "$O/host-test.sh" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
if '-I "$O/hostinc"' not in t:
    t = t.replace('-I "$M/MdePkg/Include" -I "$M/MdePkg/Include/X64" -I "$O" \\',
                  '-I "$M/MdePkg/Include" -I "$M/MdePkg/Include/X64" -I "$O/hostinc" \\')
    open(p, 'w').write(t)
print('host-test.sh include path updated')
PY
