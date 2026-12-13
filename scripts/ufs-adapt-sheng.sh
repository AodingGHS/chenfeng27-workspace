#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-adapt-sheng.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/chenfeng-local/drivers/NativeUfs"
cp -f "$D/NativeUfs.cpp" "$W/build-logs/NativeUfs.cpp.sheng-clean"
python3 - "$D/NativeUfs.cpp" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# 1. accept the device's generic compatible as well as the SM8550 one
old1 = '    match = text && contains (text, data->getLength (), "qcom,sm8550-ufshc");'
new1 = ('    match = text && (contains (text, data->getLength (), "qcom,ufshc") ||\n'
        '                        contains (text, data->getLength (), "qcom,sm8550-ufshc"));')
assert old1 in t, 'data match'
t = t.replace(old1, new1, 1)
old2 = '    match = text && contains (text, string->getLength (), "qcom,sm8550-ufshc");'
new2 = ('    match = text && (contains (text, string->getLength (), "qcom,ufshc") ||\n'
        '                        contains (text, string->getLength (), "qcom,sm8550-ufshc"));')
assert old2 in t, 'string match'
t = t.replace(old2, new2, 1)

# 2. the ADT ufshc node reaches us as an IOPlatformDevice
old3 = '  if ((!probe && !rootMode) || !OSDynamicCast (IOPlatformExpertDevice, provider)) {'
new3 = ('  if ((!probe && !rootMode) ||\n'
        '      (!OSDynamicCast (IOPlatformExpertDevice, provider) && !OSDynamicCast (IOPlatformDevice, provider))) {\n'
        '    /* chenfeng: the ADT ufshc node reaches us as an IOPlatformDevice. */')
assert old3 in t, 'provider gate'
t = t.replace(old3, new3, 1)
p.write_text(t)
print('adapted: compatible + provider gate')
PY
echo
echo "=== probe values supported by this driver ==="
grep -n 'if (probe ==' "$D/NativeUfs.cpp" | head -12
echo "UFS_ADAPT_SHENG_DONE"
