#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-note-norst.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
t = p.read_text(encoding='utf-8')
note = ('\n**注意**：`cpufull` 这版 payload 是 `--no-reset`，本来就不会自己重启（停在 `PE_init_platform` 之后）；'
        '要验证「复位落 fastboot」必须搭配带复位探针的 payload（`rst10` / `s4pe` / `s4ml`）。\n')
anchor = '### 67.7 定位通过 → 打开写入（2026-12-11 00:24）\n'
if '本来就不会自己重启' not in t:
    assert anchor in t
    t = t.replace(anchor, anchor + note, 1)
    p.write_text(t, encoding='utf-8')
    print('noted in STATUS 67.7')
else:
    print('note already present')
PY
echo "STATUS_NOTE_DONE"
