#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-probe10-build.log"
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
DRV="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cd "$HOME/UniXNU" || exit 1

cp -f "$DRV" "$TMP/NativeUfs.cpp.before-device"
cp -f "$DEV/board.toml" "$TMP/board.toml.before-probe10"
cp -f "$D" "$TMP/adt.before-probe10"

echo "=== driver: accept the ADT's IOPlatformDevice provider too ==="
python3 - "$DRV" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = 'if ((!probe && !rootMode) || !OSDynamicCast (IOPlatformExpertDevice, provider)) {'
new = ('if ((!probe && !rootMode) ||\n'
       '      (!OSDynamicCast (IOPlatformExpertDevice, provider) && !OSDynamicCast (IOPlatformDevice, provider))) {\n'
       '    /* chenfeng: the ADT ufshc node reaches us as an IOPlatformDevice. */')
assert old in t, 'provider gate not found'
p.write_text(t.replace(old, new, 1))
print('provider gate relaxed to IOPlatformDevice')
PY

echo "=== board.toml: native-ufs-probe=10 + cpus=1 ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if '"native-ufs-probe=10"' not in t:
    t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "native-ufs-probe=10",\n', 1)
if '"cpus=1"' not in t:
    t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "cpus=1",\n', 1)
t = re.sub(r'^entry_probe_[^\n]*\n', '', t, flags=re.M)
t = t.replace('panic_screen = false\n', 'panic_screen = true\n')
p.write_text(t)
print([l.strip() for l in t.splitlines() if 'ufs' in l.lower() or 'cpus=1' in l])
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
./unixnu defconfig chenfeng_defconfig -D "$DEV" > /dev/null 2>&1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/p10_1.log" 2>&1
echo "pass1 rc=$?"
tail -2 "$TMP/p10_1.log"

echo
echo "=== pass 2 $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/p10_2.log" 2>&1
echo "pass2 rc=$?"
sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null

echo
echo "=== payload + vendor_boot $(date) ==="
if [ -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" ]; then
  ./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
    --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/p10_payload.log" 2>&1
  echo "payload rc=$?"
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-ipad-ufsprobe10.img" 2>&1 | tail -1
  sha256sum "$W/out/vendor_boot-chenfeng-ipad-ufsprobe10.img"
fi

echo
echo "=== revert board.toml + generator ==="
cp -f "$TMP/board.toml.before-probe10" "$DEV/board.toml"
cp -f "$TMP/adt.before-probe10" "$D"
echo "UFS_PROBE10_DONE $(date)"
