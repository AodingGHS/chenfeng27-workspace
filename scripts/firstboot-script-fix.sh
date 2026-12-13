#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/firstboot-script-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/scripts/firstboot-build.sh')
t = p.read_text()
start = t.find('echo "=== driver (no verified root)')
end = t.find('echo\necho "=== board args')
if start == -1 or end == -1 or end < start:
    print('block not found', start, end)
else:
    t = t[:start] + 'echo "=== driver is built by the archive recipe inside the tree ==="\n\n' + t[end:]
    p.write_text(t)
    print('removed the out-of-tree driver invocation')
PY
grep -n 'driver' '/mnt/e/新建文件夹 (2)/scripts/firstboot-build.sh' | head -3
echo "FIRSTBOOT_SCRIPT_FIX_DONE"
