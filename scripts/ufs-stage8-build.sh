#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-stage8.log"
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
DEF="$DEV/configs/chenfeng_defconfig"
cd "$HOME/UniXNU" || exit 1

cp -f "$DEV/board.toml" "$TMP/board.toml.before-ufs8"
cp -f "$DEF" "$TMP/defconfig.before-ufs8"
cp -f "$D" "$TMP/adt.before-ufs8"

echo "=== defconfig: enable CONFIG_XNU_NATIVE_UFS ==="
python3 - "$DEF" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
t = t.replace('# CONFIG_XNU_NATIVE_UFS is not set', 'CONFIG_XNU_NATIVE_UFS=y')
p.write_text(t)
print('CONFIG_XNU_NATIVE_UFS=y')
PY
grep -n "NATIVE_UFS" "$DEF"

echo
echo "=== board.toml: build the archive + drop the inert [components] ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'build-arm-driver.py NativeUfs' not in t:
    t = t.replace('  "build-arm-driver.py ArmCpu",\n',
                  '  "build-arm-driver.py ArmCpu",\n  "build-arm-driver.py NativeUfs",\n', 1)
t = t.replace('\n[components]\ninclude = ["ShengUfs"]\n', '\n')
if '"cpus=1"' not in t:
    t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "cpus=1",\n', 1)
p.write_text(t)
print([l.strip() for l in t.splitlines() if 'NativeUfs' in l or 'cpus=1' in l])
PY

echo "=== ADT: zero CPU values + panic screen ==="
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

echo
echo "=== pass 1 $(date) ==="
unset CHENFENG_PMGR_FULL
rm -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$HOME/UniXNU/out/chenfeng/kernel/kernel.json"
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/ufs8_1.log" 2>&1
echo "pass1 rc=$?"
tail -2 "$TMP/ufs8_1.log"
grep -n "error:\|libShengUfs\|libNativeUfs\|force_load" "$TMP/ufs8_1.log" | tail -8
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
[ -f "$K" ] && echo "  bundle id: $(grep -c 'org.blu-sharky.NativeUfs' "$K")  ufshc: $(grep -c 'qcom,ufshc' "$K")"

echo
echo "=== pass 2 $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/ufs8_2.log" 2>&1
echo "pass2 rc=$?"
grep -n "PASS:\|Original executable differs\|error:" "$TMP/ufs8_2.log" | tail -4
sha256sum "$K" 2>/dev/null
[ -f "$K" ] && echo "  bundle id: $(grep -c 'org.blu-sharky.NativeUfs' "$K")  ufshc: $(grep -c 'qcom,ufshc' "$K")"

echo
echo "=== payload + vendor_boot $(date) ==="
if [ -f "$K" ]; then
  ./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
    --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/ufs8_payload.log" 2>&1
  echo "payload rc=$?"
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-ipad-ufs2.img" 2>&1 | tail -1
  sha256sum "$W/out/vendor_boot-chenfeng-ipad-ufs2.img"
fi

echo
echo "=== revert cpus=1 + generator (keep defconfig + archives) ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
t = re.sub(r'^  "cpus=1",\n', '', t, flags=re.M)
p.write_text(t)
PY
cp -f "$TMP/adt.before-ufs8" "$D"
echo "UFS_STAGE8_DONE $(date)"
