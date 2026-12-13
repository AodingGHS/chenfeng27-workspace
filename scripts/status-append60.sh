#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-append60.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
section = (w / 'build-logs/status-60.md').read_text(encoding='utf-8')
text = status.read_text(encoding='utf-8').rstrip('\n')
if '## 60. 根因找到' in text:
    print('section 60 already present')
    raise SystemExit
status.write_text(text + '\n\n---\n\n' + section.rstrip('\n') + '\n', encoding='utf-8')
print('appended section 60 (%d bytes)' % len(section))
PY
echo "STATUS_APPEND60_DONE"
