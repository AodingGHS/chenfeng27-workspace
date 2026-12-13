#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-arm-enable.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" "$W/build-logs/DarwinBoot.c.before-arm-enable"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '#define DARWIN_FASTBOOT_WRITE 0'
new = '#define DARWIN_FASTBOOT_WRITE 1'
assert old in t, 'switch not found'
p.write_text(t.replace(old, new, 1))
print('DARWIN_FASTBOOT_WRITE -> 1')
PY
grep -n "DARWIN_FASTBOOT_WRITE" "$F"
echo
echo "=== the write path ==="
sed -n '/misc found, %lu blocks/,/armed/p' "$F"
echo "DARWINBOOT_ARM_ENABLE_DONE"
