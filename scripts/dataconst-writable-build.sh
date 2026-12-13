#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/dataconst-writable-build.log"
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

echo "=== keep the kernel's own __DATA_CONST writable ==="
cp -f "$X/osfmk/arm64/arm_vm_init.c" "$TMP/arm_vm_init.c.before-dc"
python3 - "$X/osfmk/arm64/arm_vm_init.c" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''	arm_vm_page_granular_RNX(segDATACONSTB, segSizeDATACONST, ARM64_GRANULE_ALLOW_BLOCK);

	__builtin_arm_dsb(DSB_ISH);
'''
new = '''	/*
	 * chenfeng bring-up: on this native platform kext start (and the runtime
	 * zone creation it does) happens after machine_lockdown(), but several
	 * SECURITY_READ_ONLY_LATE globals written at runtime live in this segment
	 * -- amfi_interface_register()'s `amfi` pointer and zone_create_ext()'s
	 * zone_security_array[] both faulted with ESR 0x9600004F (write,
	 * permission fault L3).  Keep __DATA_CONST writable until kext start moves
	 * ahead of lockdown, as it is on Apple hardware.
	 */
	// arm_vm_page_granular_RNX(segDATACONSTB, segSizeDATACONST, ARM64_GRANULE_ALLOW_BLOCK);

	__builtin_arm_dsb(DSB_ISH);
'''
assert old in t, 'DATA_CONST RNX site not found'
p.write_text(t.replace(old, new, 1))
print('__DATA_CONST RNX disabled')
PY

echo
echo "=== ADT: zero values ==="
D="$DEV/scripts/make-chenfeng-adt.py"
cp -f "$D" "$TMP/adt.before-dc"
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
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/dc1.log" 2>&1
echo "pass1 rc=$?"
tail -2 "$TMP/dc1.log"

echo
echo "=== pass 2: real PMGR bridge $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/dc2.log" 2>&1
echo "pass2 rc=$?"
grep -n "PASS:\|Original executable differs\|error:" "$TMP/dc2.log" | tail -4
sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"

echo
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/dc_payload.log" 2>&1
echo "payload rc=$?"
tail -2 "$TMP/dc_payload.log"

echo
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-dcwr.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-dcwr.img"

echo
echo "=== revert the generator ==="
cp -f "$TMP/adt.before-dc" "$D"
echo "DCWR_BUILD_DONE $(date)"
