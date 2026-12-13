#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-move-arm.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" "$W/build-logs/DarwinBoot.c.before-move"

python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# 1. drop the two post-ExitBootServices calls
for line in ('        DarwinArmFastboot ();\n', '      DarwinArmFastboot ();\n'):
    assert line in t, repr(line)
    t = t.replace(line, '', 1)

# 2. arm before boot services go away, on the first attempt only
old = '    Status = gBS->ExitBootServices (mImage, Key);\n'
new = ('    //\n'
       '    // The misc write needs boot services (block I/O, pool, Print), so it has to\n'
       '    // happen before ExitBootServices; once per boot, on the first attempt.\n'
       '    //\n'
       '    if (Attempt == 0) {\n'
       '      DarwinArmFastboot ();\n'
       '    }\n'
       '    Status = gBS->ExitBootServices (mImage, Key);\n')
assert t.count(old) == 1, t.count(old)
t = t.replace(old, new, 1)

p.write_text(t)
print('arming moved before ExitBootServices')
PY

echo "=== call sites now ==="
grep -n "DarwinArmFastboot ()\|ExitBootServices (mImage" "$F"
echo
echo "=== context ==="
sed -n '/The misc write needs boot services/,+12p' "$F"
echo "DARWINBOOT_MOVE_ARM_DONE"
