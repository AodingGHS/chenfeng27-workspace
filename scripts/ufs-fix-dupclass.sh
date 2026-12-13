#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-fix-dupclass.log"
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

cp -f "$DEV/board.toml" "$TMP/board.toml.before-dupfix"
cp -f "$D" "$TMP/adt.before-dupfix"

echo "=== board.toml: drop the IOStorageFamily prelink root ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
before = t
t = t.replace('  "com.apple.iokit.IOStorageFamily",\n', '')
p.write_text(t)
print('removed root:', before != t)
print([l.strip() for l in t.splitlines() if 'IOStorage' in l])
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

echo "=== board.toml: probe=2 + cpus=1 (first look at the gates) ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
for word in ('cpus=1', 'native-ufs-probe=2'):
    if ('"%s"' % word) not in t:
        t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "%s",\n' % word, 1)
t = re.sub(r'^entry_probe_[^\n]*\n', '', t, flags=re.M)
t = t.replace('panic_screen = false\n', 'panic_screen = true\n')
p.write_text(t)
PY

echo
echo "=== pass 1 $(date) ==="
unset CHENFENG_PMGR_FULL
./unixnu defconfig chenfeng_defconfig -D "$DEV" > /dev/null 2>&1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/dup_1.log" 2>&1
echo "pass1 rc=$?"
grep -n 'prelink\b' "$TMP/dup_1.log" | tail -1 | cut -c1-200

echo
echo "=== pass 2 $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/dup_2.log" 2>&1
echo "pass2 rc=$?"
sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null

echo
echo "=== payload + vendor_boot $(date) ==="
if [ -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" ]; then
  ./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
    --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/dup_payload.log" 2>&1
  echo "payload rc=$?"
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-ipad-ufsprobe2-b.img" 2>&1 | tail -1
  sha256sum "$W/out/vendor_boot-chenfeng-ipad-ufsprobe2-b.img"
fi

echo
echo "=== revert board.toml + generator (keep the root removal) ==="
cp -f "$TMP/adt.before-dupfix" "$D"
echo "UFS_DUPFIX_DONE $(date)"
