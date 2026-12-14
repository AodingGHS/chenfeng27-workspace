#!/usr/bin/env bash
# fix: the separator is ASCII (PutText takes CHAR8)
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
python3 - "$O/Diag.c" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
t = t.replace('STATIC CONST CHAR16  mSep[] = L"----------------------------";\n', '')
t = t.replace('PutText (&L, mSep);', 'PutText (&L, "----------------------------");')
open(p, 'w').write(t)
print('fixed separator type')
PY
echo done
