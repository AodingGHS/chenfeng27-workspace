#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/amfi-writable-build.log"
TMP="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$TMP"
exec >"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
KC="$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed"
cd "$HOME/UniXNU" || exit 1

echo "=== patch libkern/amfi/amfi.c: keep the interface pointer writable ==="
cp -f "$X/libkern/amfi/amfi.c" "$TMP/amfi.c.before"
python3 - "$X/libkern/amfi/amfi.c" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = 'SECURITY_READ_ONLY_LATE(const amfi_t *) amfi = NULL;\n'
new = ('''/*
 * chenfeng bring-up: on this native platform AppleMobileFileIntegrity calls
 * amfi_interface_register() after machine_lockdown(), i.e. after the DATA_CONST
 * section that SECURITY_READ_ONLY_LATE places this pointer in has been made
 * read-only, and the store below takes a permission fault (ESR 0x9600004F).
 * Keep the pointer in plain writable data until AMFI starts before lockdown,
 * as it does on Apple hardware.
 */
const amfi_t *amfi = NULL;
''')
assert old in t, 'declaration not found'
p.write_text(t.replace(old, new, 1))
print('amfi pointer moved out of __DATA_CONST')
PY

echo
echo "=== ADT: zero values ==="
D="$DEV/scripts/make-chenfeng-adt.py"
cp -f "$D" "$TMP/adt.before-amfi"
python3 - "$D" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
subs = {
    "('cluster-type', b'P' if performance else b'E'),": "('cluster-type', struct.pack('<I', 0)),",
    "('l2-cache-id', struct.pack('<I', cluster)),": "('l2-cache-id', struct.pack('<I', 0)),",
    "('l2-cache-size', struct.pack('<I', 0x200000)),": "('l2-cache-size', struct.pack('<I', 0)),",
    "('l2-access-penalty', struct.pack('<I', 0x1e)),": "('l2-access-penalty', struct.pack('<I', 0)),",
}
for old, new in subs.items():
    assert old in t, old
    t = t.replace(old, new, 1)
p.write_text(t)
print('ADT zeroed')
PY

echo
echo "=== pass 1: kernel, PMGR stub $(date) ==="
unset CHENFENG_PMGR_FULL
rm -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$HOME/UniXNU/out/chenfeng/kernel/kernel.json"
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/am1.log" 2>&1
echo "pass1 rc=$?"
tail -2 "$TMP/am1.log"

echo
echo "=== pass 2: real PMGR bridge $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/am2.log" 2>&1
echo "pass2 rc=$?"
grep -n "PASS:\|Original executable differs\|error:" "$TMP/am2.log" | tail -4
sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"

echo
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/am_payload.log" 2>&1
echo "payload rc=$?"
tail -2 "$TMP/am_payload.log"

echo
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-amfi-rw.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-amfi-rw.img"

echo
echo "=== revert the generator ==="
cp -f "$TMP/adt.before-amfi" "$D"
echo "AMFI_RW_BUILD_DONE $(date)"
