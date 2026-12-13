#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-append.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
section = (w / 'build-logs/status-58.md').read_text(encoding='utf-8')
text = status.read_text(encoding='utf-8')
trimmed = text.rstrip('\n')
if '## 58. 内核侧面包屑' in trimmed:
    print('section 58 already present; nothing to do')
    raise SystemExit
status.write_text(trimmed + '\n\n---\n\n' + section.rstrip('\n') + '\n', encoding='utf-8')
print('appended section 58 (%d bytes)' % len(section))
PY
tail -3 "/mnt/e/新建文件夹 (2)/STATUS.md"
echo "STATUS_APPEND_DONE"
