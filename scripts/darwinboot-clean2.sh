#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-clean2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" "$W/build-logs/DarwinBoot.c.with-misc"

python3 - "$F" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# 1. call before ExitBootServices
old = '''    //
    // The misc write needs boot services (block I/O, pool, Print), so it has to
    // happen before ExitBootServices; once per boot, on the first attempt.
    //
    if (Attempt == 0) {
      DarwinArmFastboot ();
    }
'''
assert old in t, 'call site'
t = t.replace(old, '', 1)

# 2. prototype + switch (the switch value may be 0 or 1)
pattern = re.compile(
    r'STATIC VOID DarwinArmFastboot \(VOID\);\n'
    r'#ifndef DARWIN_FASTBOOT_WRITE\n'
    r'(?://[^\n]*\n)*'
    r'#define DARWIN_FASTBOOT_WRITE [01]\n'
    r'#endif\n')
t, n = pattern.subn('', t, count=1)
assert n == 1, 'prototype block'

# 3. function body
start = t.index('//\n// Arm the Android bootloader command block')
end = t.index('STATIC VOID\nDarwinBreadcrumb (', start)
t = t[:start] + t[end:]

# 4. include
t = t.replace('#include <Protocol/PartitionInfo.h>\n', '', 1)

p.write_text(t)
print('misc arming removed; breadcrumb + jump kept')
PY

echo "=== sanity ==="
grep -n "DarwinArmFastboot\|PartitionInfo" "$F" || echo "no misc code left"
grep -n "DarwinBreadcrumb (Video\|DarwinEnter (ArgsAddress" "$F"
echo
echo "=== diff stat vs HEAD ==="
git -C "$HOME/UniXNU/drivers/DarwinBoot" diff --stat -- DarwinBootPkg/Driver/DarwinBoot.c
echo "DARWINBOOT_CLEAN2_DONE"
