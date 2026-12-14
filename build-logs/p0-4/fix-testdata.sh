#!/usr/bin/env bash
# P0-4: make the full-success sample realistic (set InitrdBytes + the UNXNFAT1 head)
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
python3 - "$O/test_format.c" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
t = t.replace(
  't.InitrdState = UniXNUStateOk; t.InitrdStart = 0xB59C2000ULL; t.InitrdEnd = 0xB7577BC0ULL;\n  t.HeadState = UniXNUStateOk;',
  't.InitrdState = UniXNUStateOk; t.InitrdStart = 0xB59C2000ULL; t.InitrdEnd = 0xB7577BC0ULL;\n'
  '  t.InitrdBytes = 29060032ULL;\n'
  '  t.HeadState = UniXNUStateOk; t.Head[0] = \'U\'; t.Head[1] = \'N\'; t.Head[2] = \'X\'; t.Head[3] = \'N\';\n'
  '  t.Head[4] = \'F\'; t.Head[5] = \'A\'; t.Head[6] = \'T\'; t.Head[7] = \'1\';')
open(p, 'w').write(t)
print('test data fixed')
PY
