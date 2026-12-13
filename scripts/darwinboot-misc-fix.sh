#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-misc-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
dup = '    DarwinArmFastboot ();\n      DarwinArmFastboot ();\n'
fixed = '      DarwinArmFastboot ();\n'
n = t.count(dup)
if n:
    t = t.replace(dup, fixed)
    p.write_text(t)
print('collapsed %d duplicated call(s)' % n)
PY
echo "=== call sites now ==="
grep -n "DarwinArmFastboot" "$F"
echo "=== context around the first call ==="
sed -n '1418,1445p' "$F"
echo "DARWINBOOT_MISC_FIX_DONE"
