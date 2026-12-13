#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/board-userdata-windows.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/home/sx/UniXNU-chenfeng/board.toml')
t = p.read_text()
if 'windows = ' in t:
    print('windows already present')
else:
    old = '''[userdata]
first_lba = 0
last_lba = 59563139
lba_bytes = 4096
'''
    new = '''[userdata]
first_lba = 0
last_lba = 59563139
lba_bytes = 4096
# The OS disk images this board's root layout carries (same windows as the OS profile).
windows = [
  { name = "OS", component = "OS" },
  { name = "SystemOS", component = "Cryptex1,SystemOS", optional = true },
]
'''
    assert old in t, '[userdata] block'
    p.write_text(t.replace(old, new, 1))
    print('windows added to [userdata]')
PY
grep -n -A9 '^\[userdata\]' /home/sx/UniXNU-chenfeng/board.toml
echo "BOARD_WINDOWS_DONE"
