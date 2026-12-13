#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/rename-canonical.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/chenfeng-local/drivers"
echo "=== 1. make ShengUfs the canonical local directory ==="
if [ -d "$D/NativeUfs" ] && [ ! -L "$D/NativeUfs" ]; then
  rm -rf "$D/ShengUfs"
  mv "$D/NativeUfs" "$D/ShengUfs"
fi
ls -ld "$D/ShengUfs" "$D/NativeUfs" 2>&1
ls "$D/ShengUfs/NativeUfs.cpp" 2>&1
echo
echo "=== 2. point the wrapper at ShengUfs ==="
python3 - <<'PY'
import pathlib
for path in ('/home/sx/UniXNU/scripts/build-native-ufs.sh',):
    p = pathlib.Path(path)
    t = p.read_text()
    t = t.replace('build-arm-driver.py" NativeUfs', 'build-arm-driver.py" ShengUfs')
    t = t.replace("libNativeUfs.a", "libShengUfs.a")
    p.write_text(t)
    print('patched', path)
PY
grep -n 'build-arm-driver.py' "$HOME/UniXNU/scripts/build-native-ufs.sh" | head -2
grep -n 'libShengUfs.a\|libNativeUfs.a' "$HOME/UniXNU/scripts/build-native-ufs.sh" | head -4
echo
echo "=== 3. tree links ==="
T="$HOME/UniXNU/out/chenfeng/tree"
rm -rf "$T/drivers/NativeUfs"
ln -sfn ShengUfs "$T/drivers/NativeUfs" 2>/dev/null || true
ls -ld "$T/drivers/ShengUfs" "$T/drivers/NativeUfs" 2>&1
echo "RENAME_CANONICAL_DONE"
