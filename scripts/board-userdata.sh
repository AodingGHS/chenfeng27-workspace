#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/board-userdata.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/home/sx/UniXNU-chenfeng/board.toml')
t = p.read_text()
if '[userdata]' in t:
    print('userdata section already present')
else:
    section = '''
# Root storage geometry, from the device GPT entry named "userdata"
# (fastboot getvar partition-size:userdata = 0x38c17fb000 bytes, 4096-byte blocks).
[userdata]
first_lba = 0
last_lba = 59563139
lba_bytes = 4096
'''
    p.write_text(t.rstrip('\n') + '\n' + section)
    print('added [userdata] geometry: 59563140 blocks x 4096 = 243970621440 bytes')
PY
grep -n -A5 '^\[userdata\]' /home/sx/UniXNU-chenfeng/board.toml
echo "BOARD_USERDATA_DONE"
