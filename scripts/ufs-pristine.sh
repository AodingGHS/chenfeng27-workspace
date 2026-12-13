#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-pristine.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
SRC="$HOME/chenfeng-local/drivers/ShengUfs-src"
DST="$HOME/chenfeng-local/drivers/NativeUfs"
echo "=== back up the current (heavily patched) driver ==="
rm -rf /tmp/NativeUfs-patched
cp -a "$DST" /tmp/NativeUfs-patched
echo "backup: /tmp/NativeUfs-patched"
echo
echo "=== restore pristine sheng sources ==="
rm -rf "$DST"
mkdir -p "$DST"
cp -a "$SRC"/* "$DST"/
ls "$DST" | head -6
echo
echo "=== minimal adapts: compatible + provider gate ==="
python3 - "$DST/NativeUfs.cpp" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
a = '    match = text && contains (text, data->getLength (), "qcom,sm8550-ufshc");'
b = ('    match = text && (contains (text, data->getLength (), "qcom,ufshc") ||\n'
     '                        contains (text, data->getLength (), "qcom,sm8550-ufshc"));')
assert a in t, 'data match'
t = t.replace(a, b, 1)
a2 = '    match = text && contains (text, string->getLength (), "qcom,sm8550-ufshc");'
b2 = ('    match = text && (contains (text, string->getLength (), "qcom,ufshc") ||\n'
      '                        contains (text, string->getLength (), "qcom,sm8550-ufshc"));')
assert a2 in t, 'string match'
t = t.replace(a2, b2, 1)
a3 = '  if ((!probe && !rootMode) || !OSDynamicCast (IOPlatformExpertDevice, provider)) {'
b3 = ('  if ((!probe && !rootMode) ||\n'
      '      (!OSDynamicCast (IOPlatformExpertDevice, provider) && !OSDynamicCast (IOPlatformDevice, provider))) {')
assert a3 in t, 'provider gate'
t = t.replace(a3, b3, 1)
p.write_text(t)
print('adapted: qcom,ufshc match + IOPlatformDevice provider (nothing else)')
PY
grep -n 'qcom,ufshc\|IOPlatformDevice, provider' "$DST/NativeUfs.cpp" | head -4
echo "UFS_PRISTINE_DONE"
