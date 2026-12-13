#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/kdata-writable-build.log"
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

echo "=== patch arm_vm_init.c: keep kext data-const writable ==="
cp -f "$X/osfmk/arm64/arm_vm_init.c" "$TMP/arm_vm_init.c.before"
python3 - "$X/osfmk/arm64/arm_vm_init.c" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''	/* tighten permissions on kext read only data and code */
	arm_vm_page_granular_RNX(segPRELINKTEXTB, segSizePRELINKTEXT, ARM64_GRANULE_ALLOW_BLOCK);
	arm_vm_page_granular_RNX(segPLKDATACONSTB, segSizePLKDATACONST, ARM64_GRANULE_ALLOW_BLOCK);
'''
new = '''	/* tighten permissions on kext read only data and code */
	arm_vm_page_granular_RNX(segPRELINKTEXTB, segSizePRELINKTEXT, ARM64_GRANULE_ALLOW_BLOCK);
	/*
	 * chenfeng bring-up: AppleMobileFileIntegrity writes to a __DATA_CONST
	 * global in its start path (str wzr, [x20, #2508] with far in its own
	 * __DATA_CONST extent) and takes a permission fault (ESR 0x9600004F) once
	 * the kext read-only data has been tightened here.  That start path runs
	 * after machine_lockdown() on this native board, so keep the kext
	 * data-const mappings writable.  Re-enable once AMFI starts before
	 * lockdown, as it does on Apple hardware.
	 */
	// arm_vm_page_granular_RNX(segPLKDATACONSTB, segSizePLKDATACONST, ARM64_GRANULE_ALLOW_BLOCK);
'''
assert old in t, 'RNX block not found'
t = t.replace(old, new, 1)
p.write_text(t)
print('kext data-const RNX disabled (kept writable)')
PY

echo
echo "=== ADT: zero values (so the CPU topology parse survives) ==="
D="$DEV/scripts/make-chenfeng-adt.py"
cp -f "$D" "$TMP/adt.before-kdata"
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
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/kd1.log" 2>&1
echo "pass1 rc=$?"
tail -2 "$TMP/kd1.log"

echo
echo "=== pass 2: real PMGR bridge $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/kd2.log" 2>&1
echo "pass2 rc=$?"
grep -n "PASS:\|Original executable differs\|error:" "$TMP/kd2.log" | tail -4
sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"

echo
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/kd_payload.log" 2>&1
echo "payload rc=$?"
tail -2 "$TMP/kd_payload.log"

echo
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-kdata.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-kdata.img"

echo
echo "=== revert the generator (keep the kernel patch in the tree) ==="
cp -f "$TMP/adt.before-kdata" "$D"
echo "KDATA_BUILD_DONE $(date)"
