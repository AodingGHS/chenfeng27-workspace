#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/noroot-panic-build.log"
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

cp -f "$X/iokit/bsddev/IOKitBSDInit.cpp" "$TMP/IOKitBSDInit.cpp.before-noroot"
cp -f "$DEV/board.toml" "$TMP/board.toml.before-noroot"
cp -f "$D" "$TMP/adt.before-noroot"

echo "=== IOFindBSDRoot: no-root path panics visibly ==="
python3 - "$X/iokit/bsddev/IOKitBSDInit.cpp" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''#if XNU_TARGET_OS_OSX && defined(__arm64__)
			// The disk isn't found - have the user pick from System Recovery.
			(void)IOSetRecoveryBoot(BSD_BOOTFAIL_MEDIA_MISSING, NULL, true);
#elif XNU_TARGET_OS_IOS
			panic("Failed to mount root device");
#endif'''
new = '''#if XNU_TARGET_OS_OSX && defined(__arm64__)
			/*
			 * chenfeng bring-up: the macOS recovery path above draws an icon
			 * the console cannot show yet, which made "no root device" look
			 * exactly like a hang.  Say it out loud instead.
			 */
			panic("chenfeng: no root device (waited %d times, no IOMedia matched)", mountAttempts);
#elif XNU_TARGET_OS_IOS
			panic("Failed to mount root device");
#endif'''
assert old in t, 'macOS no-root branch not found'
t = t.replace(old, new, 1)
# also drop the 5 s sleep so the failure surfaces fast
old2 = '''	if (mountAttempts++) {
		IOLog("mount(%d) failed\\n", mountAttempts);
		IOSleep( 5 * 1000 );
	}'''
if old2 in t:
    t = t.replace(old2, '''	if (mountAttempts++) {
		IOLog("mount(%d) failed\\n", mountAttempts);
	}''', 1)
    print('removed the 5 s retry sleep')
p.write_text(t)
print('no-root now panics with the attempt count')
PY

echo
echo "=== ADT zero values + cpus=1, panic screen on ==="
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
PY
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
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/nr1.log" 2>&1
echo "pass1 rc=$?"

echo
echo "=== pass 2 $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/nr2.log" 2>&1
echo "pass2 rc=$?"
grep -n "PASS:\|Original executable differs" "$TMP/nr2.log" | tail -3
sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"

echo
echo "=== payload + vendor_boot $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/nr_payload.log" 2>&1
echo "payload rc=$?"
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-noroot.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-noroot.img"

echo
echo "=== revert board.toml + generator (keep kernel patches) ==="
cp -f "$TMP/board.toml.before-noroot" "$DEV/board.toml"
cp -f "$TMP/adt.before-noroot" "$D"
echo "NOROOT_BUILD_DONE $(date)"
