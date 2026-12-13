#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-stage6.log"
TMP="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$TMP"
exec >"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
KC="$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed"
D="$DEV/scripts/make-chenfeng-adt.py"
cd "$HOME/UniXNU" || exit 1
cp -f "$D" "$TMP/adt.before-ufs6"

python3 - "$D" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
for old, new in {
    "('cluster-type', b'P' if performance else b'E'),": "('cluster-type', struct.pack('<I', 0)),",
    "('l2-cache-id', struct.pack('<I', cluster)),": "('l2-cache-id', struct.pack('<I', 0)),",
    "('l2-cache-size', struct.pack('<I', 0x200000)),": "('l2-cache-size', struct.pack('<I', 0)),",
    "('l2-access-penalty', struct.pack('<I', 0x1e)),": "('l2-access-penalty', struct.pack('<I', 0)),",
}.items():
    assert old in t, old
    t = t.replace(old, new, 1)
p.write_text(t)
PY

echo "=== how build-arm-driver.py treats NativeUfs ==="
sed -n '80,120p' "$HOME/UniXNU/out/chenfeng/tree/scripts/build-arm-driver.py"

echo
echo "=== pass 1 only, then inspect the link inputs ==="
unset CHENFENG_PMGR_FULL
rm -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$HOME/UniXNU/out/chenfeng/kernel/kernel.json"
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/ufs6_1.log" 2>&1
echo "pass1 rc=$?"
tail -2 "$TMP/ufs6_1.log"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
ls -l "$K"
echo "  bundle id in kernel : $(grep -c 'org.blu-sharky.NativeUfs' "$K" 2>/dev/null)"
echo "  ufs strings in kernel: $(grep -c 'qcom,ufshc' "$K" 2>/dev/null)"
echo "  archive size        : $(stat -c%s "$HOME/UniXNU/out/chenfeng/tree/build/native-ufs/libNativeUfs.a" 2>/dev/null)"
echo
echo "=== link map: what got archived ==="
grep -n "libNativeUfs\|native-ufs" "$TMP/ufs6_1.log" | head -5
cp -f "$TMP/adt.before-ufs6" "$D"
echo "UFS_STAGE6_DONE $(date)"
