#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/werror-field-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
for path in ('/home/sx/UniXNU/scripts/build-arm-driver.py',
             '/home/sx/UniXNU/out/chenfeng/tree/scripts/build-arm-driver.py'):
    p = pathlib.Path(path)
    if not p.is_file():
        print('missing', path); continue
    t = p.read_text()
    if 'missing-designated-field-initializers' in t:
        print('already patched', path); continue
    old = "                '-Wno-unnecessary-virtual-specifier', '-I', str(ROOT / '.cache/xnu-work/osfmk')])"
    new = ("                '-Wno-unnecessary-virtual-specifier', '-Wno-missing-designated-field-initializers',\n"
           "                '-I', str(ROOT / '.cache/xnu-work/osfmk')])")
    assert old in t, path
    p.write_text(t.replace(old, new, 1))
    print('patched', path)
PY
echo "WERROR_FIELD_FIX_DONE"
