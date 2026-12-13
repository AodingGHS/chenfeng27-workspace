#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-append59.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
section = (w / 'build-logs/status-59.md').read_text(encoding='utf-8')
text = status.read_text(encoding='utf-8').rstrip('\n')
if '## 59. 阶梯面包屑' in text:
    print('section 59 already present; nothing to do')
    raise SystemExit
status.write_text(text + '\n\n' + section.rstrip('\n') + '\n', encoding='utf-8')
print('appended section 58.8 + 59 (%d bytes)' % len(section))
PY
grep -n "^## 59\|^### 58.8" "/mnt/e/新建文件夹 (2)/STATUS.md"
echo "STATUS_APPEND59_DONE"
