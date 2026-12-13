#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/wrapper-selfcontained.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
for path in ('/home/sx/UniXNU/scripts/build-native-ufs.sh',
             '/home/sx/UniXNU/out/chenfeng/tree/scripts/build-native-ufs.sh'):
    p = pathlib.Path(path)
    if not p.is_file():
        print('missing', path); continue
    t = p.read_text()
    if 'self-contained flags' in t:
        print('already patched', path); continue
    old = "extra += ['-DNATIVE_UFS_SOURCE_API=1']"
    new = ("extra += ['-DNATIVE_UFS_SOURCE_API=1']\n"
           "# self-contained flags: the XNU build injects -include meta_features.h from a directory that\n"
           "# only exists inside the xnu build products; drop it and suppress the one warning the newer\n"
           "# kernel headers raise, so this archive builds without depending on script patches.\n"
           "extra += ['-Wno-missing-designated-field-initializers']")
    assert old in t, path
    t = t.replace(old, new, 1)
    old2 = "        elif value == '-Werror':"
    new2 = ("        elif value == '-include':\n"
            "            i += 2\n"
            "        elif value == '-Werror':")
    assert old2 in t, path + ' loop'
    t = t.replace(old2, new2, 1)
    p.write_text(t)
    print('patched', path)
PY
echo "WRAPPER_SELFCONTAINED_DONE"
