#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/revert-rename.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/chenfeng-local/drivers"
echo "=== 1. back to the NativeUfs component name this build uses ==="
if [ -d "$D/ShengUfs" ] && [ ! -L "$D/ShengUfs" ]; then
  rm -rf "$D/NativeUfs"
  mv "$D/ShengUfs" "$D/NativeUfs"
fi
ls -ld "$D/NativeUfs"; ls "$D/NativeUfs/NativeUfs.cpp"
python3 - <<'PY'
import pathlib
p = pathlib.Path('/home/sx/UniXNU/scripts/build-native-ufs.sh')
t = p.read_text()
t = t.replace('build-arm-driver.py" ShengUfs', 'build-arm-driver.py" NativeUfs')
t = t.replace('libShengUfs.a', 'libNativeUfs.a')
p.write_text(t)
print('wrapper back to NativeUfs')
PY
grep -n 'build-arm-driver.py' "$HOME/UniXNU/scripts/build-native-ufs.sh" | head -2
echo
echo "=== 2. only drop -include when it names meta_features.h ==="
python3 - <<'PY'
import pathlib
p = pathlib.Path('/home/sx/UniXNU/scripts/build-native-ufs.sh')
t = p.read_text()
old = "        elif value == '-include':\n            i += 2"
new = ("        elif value == '-include' and i + 1 < len(args) and args[i + 1].endswith('meta_features.h'):\n"
       "            i += 2")
assert old in t, 'include branch'
p.write_text(t.replace(old, new, 1))
print('include branch narrowed to meta_features.h')
PY
grep -n "meta_features" "$HOME/UniXNU/scripts/build-native-ufs.sh" | head -3
echo
echo "=== 3. tree link ==="
T="$HOME/UniXNU/out/chenfeng/tree"
rm -f "$T/drivers/NativeUfs" "$T/drivers/ShengUfs"
ln -s "$D/NativeUfs" "$T/drivers/NativeUfs"
ls -ld "$T/drivers/NativeUfs"
echo "REVERT_RENAME_DONE"
