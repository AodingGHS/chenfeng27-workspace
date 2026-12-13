#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-misc-dedup.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''    Size   = BlockIo->Media->BlockSize;
    Sector = AllocatePool (Size);
    if (Sector == NULL) {
      break;
    }
    Size = BlockIo->Media->BlockSize;
'''
new = '''    Size = BlockIo->Media->BlockSize;
'''
assert old in t
p.write_text(t.replace(old, new, 1))
print('removed the duplicated allocation')
PY
sed -n '/^DARWINBOOT_FASTBOOT_WRITE\|Size = BlockIo->Media->BlockSize;/,+6p' "$F" | head -12
echo "DARWINBOOT_MISC_DEDUP_DONE"
