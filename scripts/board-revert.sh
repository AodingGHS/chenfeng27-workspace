#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/board-revert.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/home/sx/UniXNU-chenfeng/board.toml')
t = p.read_text()
before = t
t = t.replace('  "component:NativeUfs",\n', '')
t = t.replace('  "build-arm-driver.py NativeUfs",\n', '')
t = t.replace('  "build-arm-driver.py ShengUfs",\n', '')
p.write_text(t)
print('native ufs archive entry removed:', before != t)
print('remaining NativeUfs lines:', [l.strip() for l in t.splitlines() if 'Ufs' in l])
PY
echo "BOARD_REVERT_DONE"
