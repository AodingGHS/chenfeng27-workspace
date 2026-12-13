#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-101-append.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
section = (w / 'build-logs/status-101.md').read_text(encoding='utf-8')
text = status.read_text(encoding='utf-8').rstrip('\n')
if '## 101. 换成正确的 SM8550 版' in text:
    print('already present')
else:
    status.write_text(text + '\n\n---\n\n' + section.rstrip('\n') + '\n', encoding='utf-8')
    print('appended section 101')
PY
echo "STATUS_101_APPEND_DONE"
