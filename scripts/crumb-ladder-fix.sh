#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-ladder-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/arm64/start.s"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
subs = {
    '\tCHENFENG_CRUMB x0, 64, 0xff00, 0x0000\t// A: 绿，入口第一条':
        '\tCHENFENG_CRUMB x0, 64, 0xff00, 0x0000\t\t// A: green, first instruction',
    '\tCHENFENG_CRUMB x20, 128, 0xff00, 0x00ff\t// B: 黄，bootstrap 页表建好':
        '\tCHENFENG_CRUMB x20, 128, 0xff00, 0x00ff\t// B: yellow, bootstrap tables built',
    '\tCHENFENG_CRUMB x20, 192, 0x0000, 0x00ff\t// C: 红，MMU 打开前':
        '\tCHENFENG_CRUMB x20, 192, 0x0000, 0x00ff\t// C: red, just before the MMU goes on',
}
for old, new in subs.items():
    assert old in t, old
    t = t.replace(old, new, 1)
p.write_text(t)
print('comments made ASCII')
PY
cp -f "$F" "$W/build-logs/start.s.ladder"
echo "sha256: $(sha256sum "$F")"
echo
sed -n '/chenfeng bring-up breadcrumb:/,/\.endm/p' "$F"
echo "..."
sed -n '495,505p;660,670p;795,805p' "$F"
echo "CRUMB_LADDER_FIX_DONE"
