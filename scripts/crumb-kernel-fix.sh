#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-kernel-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/arm64/start.s"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = 'LEXT(_start)\n\t//\n\tb\tEXT(start_first_cpu)\n'
new = 'LEXT(_start)\n\tb\tEXT(start_first_cpu)\n'
if old in t:
    p.write_text(t.replace(old, new, 1))
    print('dropped the stray comment line after LEXT(_start)')
else:
    print('nothing to fix')
PY
sed -n '/^LEXT(_start)/,+3p' "$F"
echo "sha256: $(sha256sum "$F")"
echo "CRUMB_KERNEL_FIX_DONE"
