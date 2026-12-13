#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/include-abs.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
paths = ['/home/sx/UniXNU/scripts/build-arm-driver.py',
         '/home/sx/UniXNU/out/chenfeng/tree/scripts/build-arm-driver.py']
done = 0
for path in paths:
    p = pathlib.Path(path)
    if not p.is_file():
        print('missing', path); continue
    t = p.read_text()
    if 'meta_features_abs' in t:
        print('already patched', path); continue
    anchor = "_mf = ROOT / 'build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/pexpert/DEVELOPMENT/meta_features.h'"
    if anchor not in t:
        # insert the block right after the warning list
        old = "                '-Wno-unnecessary-virtual-specifier', '-I', str(ROOT / '.cache/xnu-work/osfmk')])"
        if old not in t:
            print('anchor missing', path); continue
        t = t.replace(old, old + "\nmeta_features_abs = ROOT / 'build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/pexpert/DEVELOPMENT/meta_features.h'", 1)
    # rewrite the -include argument to an absolute path when the file exists
    if "command[command.index('-include') + 1] = str(meta_features_abs)" not in t:
        marker = "component = args.component"
        if marker not in t:
            print('marker missing', path); continue
        t = t.replace(marker,
                      ("if 'meta_features_abs' in globals() and meta_features_abs.is_file() and '-include' in command:\n"
                       "    command[command.index('-include') + 1] = str(meta_features_abs)\n") + marker, 1)
    p.write_text(t)
    print('patched', path)
    done += 1
print('done', done)
PY
echo "INCLUDE_ABS_DONE"
