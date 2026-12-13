#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/wrapper-link-driver.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/home/sx/UniXNU/scripts/build-native-ufs.sh')
t = p.read_text()
if 'chenfeng-local/drivers' in t:
    print('already patched')
else:
    old = 'ROOT="$(cd "$(dirname "$0")/.." && pwd)"'
    new = old + '''
# The build links drivers from the catalogue; this board's driver lives outside the repository, so
# make sure the tree sees it under the component name before the recipe asks for its sources.
if [ ! -e "$ROOT/drivers/NativeUfs" ] && [ -d "$HOME/chenfeng-local/drivers/NativeUfs" ]; then
  ln -sfn "$HOME/chenfeng-local/drivers/NativeUfs" "$ROOT/drivers/NativeUfs"
fi'''
    assert old in t
    p.write_text(t.replace(old, new, 1))
    print('wrapper: driver link self-heal added')
PY
grep -n 'chenfeng-local/drivers' "$HOME/UniXNU/scripts/build-native-ufs.sh" | head -2
echo "WRAPPER_LINK_DRIVER_DONE"
