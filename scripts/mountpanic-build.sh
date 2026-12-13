#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/mountpanic-build.log"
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
D="$DEV/scripts/make-chenfeng-adt.py"
cd "$HOME/UniXNU" || exit 1

cp -f "$X/bsd/kern/bsd_init.c" "$TMP/bsd_init.c.before-panic"
cp -f "$X/iokit/bsddev/IOKitBSDInit.cpp" "$TMP/IOKitBSDInit.cpp.before"
cp -f "$D" "$TMP/adt.before-mp"
cp -f "$DEV/board.toml" "$TMP/board.toml.before-mp"

echo "=== bsd_init.c: panic with the mount errno ==="
python3 - "$X/bsd/kern/bsd_init.c" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '\t\tprintf("cannot mount root, errno = %d\\n", err);\n'
new = ('\t\t/* chenfeng bring-up: the console is not visible yet, so surface the\n'
       '\t\t * failure as a panic instead of looping forever. */\n'
       '\t\tpanic("chenfeng: cannot mount root, errno = %d", err);\n')
assert old in t, 'cannot-mount-root printf not found'
p.write_text(t.replace(old, new, 1))
print('mount failure now panics with errno')
PY

echo
echo "=== IOKitBSDInit.cpp: IOBSD wait 30 s -> 1 s ==="
python3 - "$X/iokit/bsddev/IOKitBSDInit.cpp" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = 'if ((service = IOService::waitForMatchingService(matching, 30ULL * kSecondScale))) {'
new = 'if ((service = IOService::waitForMatchingService(matching, 1ULL * kSecondScale))) {'
assert old in t, 'waitForMatchingService(30 s) not found'
p.write_text(t.replace(old, new, 1))
print('IOBSD matching wait shortened to 1 s')
PY

echo
echo "=== ADT zero values ==="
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
print('no probe keys, panic_screen = true')
PY

echo
echo "=== pass 1 $(date) ==="
unset CHENFENG_PMGR_FULL
rm -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$HOME/UniXNU/out/chenfeng/kernel/kernel.json"
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/mp1.log" 2>&1
echo "pass1 rc=$?"
tail -2 "$TMP/mp1.log"

echo
echo "=== pass 2 $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/mp2.log" 2>&1
echo "pass2 rc=$?"
grep -n "PASS:\|Original executable differs" "$TMP/mp2.log" | tail -3
sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"

echo
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/mp_payload.log" 2>&1
echo "payload rc=$?"

echo
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-mountpanic.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-mountpanic.img"

echo
echo "=== revert board.toml + generator (keep the kernel patches) ==="
cp -f "$TMP/board.toml.before-mp" "$DEV/board.toml"
cp -f "$TMP/adt.before-mp" "$D"
echo "MOUNTPANIC_BUILD_DONE $(date)"
