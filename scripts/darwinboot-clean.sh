#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-clean.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" "$W/build-logs/DarwinBoot.c.with-misc"

python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# 1. the call before ExitBootServices
old = '''    //
    // The misc write needs boot services (block I/O, pool, Print), so it has to
    // happen before ExitBootServices; once per boot, on the first attempt.
    //
    if (Attempt == 0) {
      DarwinArmFastboot ();
    }
'''
assert old in t
t = t.replace(old, '', 1)

# 2. the prototype and the switch
old = '''STATIC VOID DarwinArmFastboot (VOID);
#ifndef DARWIN_FASTBOOT_WRITE
// 0: only locate and report the misc partition; 1: also write the one-shot
// "bootonce-bootloader" command so the next reset lands in fastboot.
#define DARWIN_FASTBOOT_WRITE 0
#endif
'''
assert old in t
t = t.replace('STATIC VOID DarwinBreadcrumb (UINT64 FrameBuffer, UINT64 Stride, UINT64 Depth);\n' + old,
              'STATIC VOID DarwinBreadcrumb (UINT64 FrameBuffer, UINT64 Stride, UINT64 Depth);\n', 1)

# 3. the function itself: from its comment block up to the closing brace before DarwinBreadcrumb
start = t.index('//\n// Arm the Android bootloader command block')
end = t.index('STATIC VOID\nDarwinBreadcrumb (', start)
t = t[:start] + t[end:]

# 4. the include (keep the file identical to the breadcrumb-only version)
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
echo "DARWINBOOT_CLEAN_DONE"
