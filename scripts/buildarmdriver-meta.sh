#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/buildarmdriver-meta.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/home/sx/UniXNU/scripts/build-arm-driver.py')
t = p.read_text()
if 'meta_features' in t:
    print('already patched')
else:
    old = "                '-Wno-unnecessary-virtual-specifier', '-I', str(ROOT / '.cache/xnu-work/osfmk')])"
    new = ("                '-Wno-unnecessary-virtual-specifier', '-I', str(ROOT / '.cache/xnu-work/osfmk')])\n"
           "# The XNU build passes -include meta_features.h; its only copies live in the per-subsystem\n"
           "# DEVELOPMENT dirs. Without one on the include path clang-24 aborts in the parser.\n"
           "_mf = ROOT / 'build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/pexpert/DEVELOPMENT/meta_features.h'\n"
           "if _mf.is_file():\n"
           "    command += ['-I', str(_mf.parent)]")
    assert old in t, 'anchor'
    p.write_text(t.replace(old, new, 1))
    print('build-arm-driver.py: meta_features.h include path added')
PY
grep -n 'meta_features' /home/sx/UniXNU/scripts/build-arm-driver.py | head -3
echo "BUILDARMDRIVER_META_DONE"
