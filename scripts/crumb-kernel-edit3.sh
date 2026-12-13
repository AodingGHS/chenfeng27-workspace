#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-kernel-edit3.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
F="$X/osfmk/arm64/start.s"

python3 - "$F" <<'PY'
import pathlib, sys

path = pathlib.Path(sys.argv[1])
text = path.read_text()
marker = '\t// chenfeng bring-up breadcrumb #2'
start = text.index(marker)
end = text.index('\tb\tEXT(start_first_cpu)', start)
removed = text[start:end]
assert 'movz\tw15, #0xff00' in removed, 'unexpected block'
path.write_text(text[:start] + text[end:])
print('removed the entry block: %d bytes' % len(removed))
PY

echo "=== around _start now ==="
sed -n '/^LEXT(_start)/,/^LowExceptionVectorBase/p' "$F" | head -12
echo
echo "=== around start_first_cpu now ==="
sed -n '/^LEXT(start_first_cpu)/,+40p' "$F"
echo
echo "=== git diff stat (crumb + the tunables patch live in this file) ==="
git -C "$X" diff --stat -- osfmk/arm64/start.s
echo "sha256: $(sha256sum "$F")"
echo "CRUMB_KERNEL_EDIT3_DONE"
