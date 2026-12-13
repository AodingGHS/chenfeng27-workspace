#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-stage10.log"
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
T="$HOME/UniXNU/out/chenfeng/tree"
cd "$HOME/UniXNU" || exit 1

cp -f "$DEV/board.toml" "$TMP/board.toml.before-ufs10"
cp -f "$D" "$TMP/adt.before-ufs10"

echo "=== config: where does the build read it from? ==="
ls -l "$T/.config" 2>/dev/null || echo "  no tree/.config"
grep -c "NATIVE_UFS" "$T/.config" 2>/dev/null || true

echo "=== regenerate the config from the defconfig ==="
./unixnu defconfig chenfeng_defconfig -D "$DEV" > "$TMP/ufs10_defconfig.log" 2>&1
echo "defconfig rc=$?"
tail -2 "$TMP/ufs10_defconfig.log"
grep -n "NATIVE_UFS" "$T/.config" 2>/dev/null | head -3

echo "=== board.toml: cpus=1 + the UFS wrapper recipe + IOStorageFamily root ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
t = t.replace('"build-arm-driver.py NativeUfs"', '"build-native-ufs.sh"')
if 'build-native-ufs.sh' not in t:
    t = t.replace('  "build-arm-driver.py ArmCpu",\n',
                  '  "build-arm-driver.py ArmCpu",\n  "build-native-ufs.sh",\n', 1)
if 'com.apple.iokit.IOStorageFamily' not in t:
    t = t.replace('  "com.apple.security.AppleImage4",\n',
                  '  "com.apple.security.AppleImage4",\n  "com.apple.iokit.IOStorageFamily",\n', 1)
if '"cpus=1"' not in t:
    t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "cpus=1",\n', 1)
p.write_text(t)
print([l.strip() for l in t.splitlines() if 'ufs' in l.lower() or 'cpus=1' in l or 'IOStorage' in l])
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

echo
echo "=== pass 1 $(date) ==="
unset CHENFENG_PMGR_FULL
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/ufs10_1.log" 2>&1
echo "pass1 rc=$?"
grep -n "libShengUfs\|libNativeUfs\|Undefined\|error:" "$TMP/ufs10_1.log" | tail -6
ls -l "$T/build/sheng-ufs/libShengUfs.a" 2>/dev/null || echo "  build/sheng-ufs/libShengUfs.a missing"

echo
echo "=== pass 2 $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/ufs10_2.log" 2>&1
echo "pass2 rc=$?"
grep -n "Undefined\|PASS:\|Original executable differs" "$TMP/ufs10_2.log" | tail -4
sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null

echo
echo "=== payload + vendor_boot $(date) ==="
if [ -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" ]; then
  ./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
    --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/ufs10_payload.log" 2>&1
  echo "payload rc=$?"
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-ipad-ufs4.img" 2>&1 | tail -1
  sha256sum "$W/out/vendor_boot-chenfeng-ipad-ufs4.img"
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
cp -f "$TMP/adt.before-ufs10" "$D"
echo "UFS_STAGE10_DONE $(date)"
