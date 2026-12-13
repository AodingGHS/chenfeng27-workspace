#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-stage2.log"
TMP="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$TMP"
exec >"$LOG" 2>&1

DRV="$HOME/chenfeng-local/drivers/ShengUfs/NativeUfs.cpp"
G="$HOME/UniXNU-chenfeng/scripts/make-chenfeng-adt.py"

echo "=== 1. how the driver matches ==="
grep -n "sm8550-ufshc\|contains (text" "$DRV" | head -6

echo
echo "=== 2. patch the compatible match ==="
python3 - "$DRV" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = 'match = text && contains (text, data->getLength (), "qcom,sm8550-ufshc");'
new = 'match = text && (contains (text, data->getLength (), "qcom,ufshc") ||\n                        contains (text, data->getLength (), "qcom,sm8550-ufshc"));'
assert old in t, 'data match site'
t = t.replace(old, new, 1)
old2 = 'match = text && contains (text, data->getLength (), "qcom,sm8550-ufshc");'
new2 = 'match = text && (contains (text, string->getLength (), "qcom,ufshc") ||\n                        contains (text, string->getLength (), "qcom,sm8550-ufshc"));'
t = t.replace('match = text && contains (text, string->getLength (), "qcom,sm8550-ufshc");', new2, 1)
p.write_text(t)
print('match now accepts qcom,ufshc')
PY
grep -n "qcom,ufshc" "$DRV" | head -4

echo
echo "=== 3. does the generator already know about ufs? ==="
grep -n "ufs\|UFS" "$G" | head -6

echo
echo "=== 4. components.toml: NativeUfs entry ==="
grep -n -A10 'NativeUfs' "$HOME/UniXNU/components.toml" 2>/dev/null | head -20

echo
echo "=== 5. how the payload picks drivers ==="
grep -n "component\|drivers" "$HOME/UniXNU/scripts/unixnu/payload.py" | head -20
echo "UFS_STAGE2_DONE"
