#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/board-args-clean.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib, re
p = pathlib.Path('/home/sx/UniXNU-chenfeng/board.toml')
t = p.read_text()
t = re.sub(r'^  "(native-ufs-[^"]*|pmgr=[^"]*)",\n', '', t, flags=re.M)
p.write_text(t)
print('remaining ufs/pmgr args:', [l.strip() for l in t.splitlines() if 'native-ufs' in l or 'pmgr=' in l])
PY
echo "BOARD_ARGS_CLEAN_DONE"
