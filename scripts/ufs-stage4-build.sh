#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-stage4.log"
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

cp -f "$DEV/board.toml" "$TMP/board.toml.before-ufs"
cp -f "$D" "$TMP/adt.before-ufs4"

echo "=== board.toml: add the UFS recipe to the kernel archives ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'build-arm-driver.py ShengUfs' not in t:
    anchor = '  "build-arm-driver.py ArmCpu",\n'
    assert anchor in t
    t = t.replace(anchor, anchor + '  "build-arm-driver.py ShengUfs",\n', 1)
    p.write_text(t)
    print('added build-arm-driver.py ShengUfs')
else:
    print('already present')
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

echo "=== board.toml: cpus=1, panic screen, no probe ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if '"cpus=1"' not in t:
    t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "cpus=1",\n', 1)
t = re.sub(r'^entry_probe_[^\n]*\n', '', t, flags=re.M)
t = t.replace('panic_screen = false\n', 'panic_screen = true\n')
p.write_text(t)
PY

echo
echo "=== pass 1 $(date) ==="
unset CHENFENG_PMGR_FULL
rm -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$HOME/UniXNU/out/chenfeng/kernel/kernel.json"
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/ufs1.log" 2>&1
echo "pass1 rc=$?"
tail -3 "$TMP/ufs1.log"
grep -n "error:\|ShengUfs\|NativeUfs" "$TMP/ufs1.log" | tail -12

echo
echo "=== pass 2 $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/ufs2.log" 2>&1
echo "pass2 rc=$?"
grep -n "PASS:\|Original executable differs\|error:" "$TMP/ufs2.log" | tail -5
sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null

echo
echo "=== payload + vendor_boot $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/ufs_payload.log" 2>&1
echo "payload rc=$?"
tail -3 "$TMP/ufs_payload.log"
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-ufs.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-ufs.img" 2>/dev/null

echo
echo "=== revert generator + kernel_args (keep the UFS archives entry) ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
t = re.sub(r'^  "cpus=1",\n', '', t, flags=re.M)
p.write_text(t)
PY
cp -f "$TMP/adt.before-ufs4" "$D"
echo "UFS_STAGE4_DONE $(date)"
