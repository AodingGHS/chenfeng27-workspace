#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/wrapper-meta-features.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/home/sx/UniXNU/scripts/build-native-ufs.sh')
t = p.read_text()
if "meta_features" in t:
    print('already patched')
else:
    old = """for d in ('iokit/DEVELOPMENT', 'osfmk/DEVELOPMENT', 'pexpert/DEVELOPMENT'):
    p = objroot / d
    if p.is_dir():
        extra += ['-I', str(p)]"""
    new = """for d in ('iokit/DEVELOPMENT', 'osfmk/DEVELOPMENT', 'pexpert/DEVELOPMENT'):
    p = objroot / d
    if p.is_dir():
        extra += ['-I', str(p)]
# the XNU build passes -include meta_features.h; each subsystem's DEVELOPMENT dir carries a copy,
# and without one of them in the include path clang-24 crashes in the parser instead of failing cleanly.
for d in ('pexpert/DEVELOPMENT', 'osfmk/DEVELOPMENT', 'bsd/DEVELOPMENT'):
    p = objroot / d / 'meta_features.h'
    if p.is_file():
        extra += ['-I', str(p.parent)]
        break"""
    assert old in t, 'anchor'
    p.write_text(t.replace(old, new, 1))
    print('wrapper: meta_features.h include path added')
PY
grep -n 'meta_features' /home/sx/UniXNU/scripts/build-native-ufs.sh | head -4
echo "WRAPPER_META_FEATURES_DONE"
