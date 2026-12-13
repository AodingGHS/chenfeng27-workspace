#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/wrapper-selfheal.log"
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
    if 'self-heal the driver directory' in t:
        print('already patched', path); continue
    old = 'ROOT="$(cd "$(dirname "$0")/.." && pwd)"'
    new = (old + '\n'
           '# self-heal the driver directory: the component id is ShengUfs, while the recipe name this\n'
           '# board uses is NativeUfs; build-arm-driver.py resolves the source as drivers/<id>/.\n'
           'if [ ! -e "$ROOT/drivers/NativeUfs" ] && [ -d "$ROOT/drivers/ShengUfs" ]; then\n'
           '  ln -sfn ShengUfs "$ROOT/drivers/NativeUfs"\n'
           'fi\n'
           'if [ ! -e "$ROOT/drivers/ShengUfs" ] && [ -d "$ROOT/drivers/NativeUfs" ]; then\n'
           '  ln -sfn NativeUfs "$ROOT/drivers/ShengUfs"\n'
           'fi')
    assert old in t, path
    p.write_text(t.replace(old, new, 1))
    print('patched', path)
PY
T="$HOME/UniXNU/out/chenfeng/tree"
ln -sfn ShengUfs "$T/drivers/NativeUfs" 2>/dev/null || true
ln -sfn NativeUfs "$T/drivers/ShengUfs" 2>/dev/null || true
# the two must not point at each other; make NativeUfs a real link to the local source
rm -f "$T/drivers/NativeUfs"
ln -s "$HOME/chenfeng-local/drivers/NativeUfs" "$T/drivers/NativeUfs"
ls -ld "$T/drivers/NativeUfs" "$T/drivers/ShengUfs" 2>&1
echo "WRAPPER_SELFHEAL_DONE"
