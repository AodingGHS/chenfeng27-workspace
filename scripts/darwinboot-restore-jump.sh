#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-restore-jump.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" "$W/build-logs/DarwinBoot.c.before-restore"

python3 - "$F" <<'PY'
import pathlib, sys

p = pathlib.Path(sys.argv[1])
t = p.read_text()

old1 = '''      if (Excluded == NULL) {
        DarwinBreadcrumb (Video[0], Video[2], Video[5]);
      DarwinArmFastboot ();
      /* DARWINBOOT_NOJUMP: hold here instead of jumping */
      CpuDeadLoop ();
        CpuDeadLoop ();
      }
'''
new1 = '''      if (Excluded == NULL) {
        DarwinBreadcrumb (Video[0], Video[2], Video[5]);
        DarwinArmFastboot ();
        DarwinEnter (ArgsAddress, Address + Kernel.Entry - Kernel.Base, Address, WindowSize, Video[0], Video[2] * Video[4]);
      }
'''
assert old1 in t, 'first nojump block not found'
t = t.replace(old1, new1, 1)

old2 = '''      DarwinBreadcrumb (Video[0], Video[2], Video[5]);
      DarwinArmFastboot ();
      /* DARWINBOOT_NOJUMP: hold here instead of jumping */
      CpuDeadLoop ();
      CpuDeadLoop ();
    }
'''
new2 = '''      DarwinBreadcrumb (Video[0], Video[2], Video[5]);
      DarwinArmFastboot ();
      DarwinEnter (ArgsAddress, Address + Kernel.Entry - Kernel.Base, Address, HeadSize, Video[0], Video[2] * Video[4]);
    }
'''
assert old2 in t, 'second nojump block not found'
t = t.replace(old2, new2, 1)

p.write_text(t)
print('restored both DarwinEnter calls, keeping breadcrumb + fastboot arming')
PY

echo
echo "=== call sites ==="
grep -n "DarwinBreadcrumb (Video\|DarwinArmFastboot ()\|DarwinEnter (ArgsAddress\|DARWINBOOT_NOJUMP" "$F"
echo
echo "=== diff vs HEAD (should be: include, prototypes, breadcrumb+arm+jump) ==="
git -C "$HOME/UniXNU/drivers/DarwinBoot" diff --stat -- DarwinBootPkg/Driver/DarwinBoot.c
git -C "$HOME/UniXNU/drivers/DarwinBoot" diff -- DarwinBootPkg/Driver/DarwinBoot.c | grep -E "^[+-].*(DarwinBreadcrumb|DarwinArmFastboot|DarwinEnter|CpuDeadLoop)" | head -20
echo "DARWINBOOT_RESTORE_JUMP_DONE"
