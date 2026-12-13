#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-stage9.log"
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

cp -f "$DEV/board.toml" "$TMP/board.toml.before-ufs9"
cp -f "$D" "$TMP/adt.before-ufs9"

echo "=== board.toml: cpus=1 for the build ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if '"cpus=1"' not in t:
    t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "cpus=1",\n', 1)
p.write_text(t)
print('cpus=1 set')
PY

echo "=== ADT: zero CPU values ==="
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
print('ADT zeroed')
PY

echo "=== force a full XNU rebuild ==="
rm -rf "$HOME/UniXNU/out/chenfeng/tree/build/xnu"
rm -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$HOME/UniXNU/out/chenfeng/kernel/kernel.json"
echo "removed build/xnu"

echo
echo "=== pass 1 $(date) ==="
unset CHENFENG_PMGR_FULL
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/ufs9_1.log" 2>&1
echo "pass1 rc=$?"
tail -2 "$TMP/ufs9_1.log"
grep -n "XNU_NATIVE_UFS\|libShengUfs\|force_load\|error:" "$TMP/ufs9_1.log" | tail -8
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
[ -f "$K" ] && echo "  bundle id: $(grep -c 'org.blu-sharky.NativeUfs' "$K")  ufshc: $(grep -c 'qcom,ufshc' "$K")"

echo
echo "=== pass 2 $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/ufs9_2.log" 2>&1
echo "pass2 rc=$?"
grep -n "PASS:\|Original executable differs\|error:" "$TMP/ufs9_2.log" | tail -4
sha256sum "$K" 2>/dev/null
[ -f "$K" ] && echo "  bundle id: $(grep -c 'org.blu-sharky.NativeUfs' "$K")  ufshc: $(grep -c 'qcom,ufshc' "$K")"

echo
echo "=== payload + vendor_boot $(date) ==="
if [ -f "$K" ]; then
  ./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
    --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/ufs9_payload.log" 2>&1
  echo "payload rc=$?"
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-ipad-ufs3.img" 2>&1 | tail -1
  sha256sum "$W/out/vendor_boot-chenfeng-ipad-ufs3.img"
fi

echo
echo "=== revert cpus=1 + generator ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
t = re.sub(r'^  "cpus=1",\n', '', t, flags=re.M)
p.write_text(t)
PY
cp -f "$TMP/adt.before-ufs9" "$D"
echo "UFS_STAGE9_DONE $(date)"
