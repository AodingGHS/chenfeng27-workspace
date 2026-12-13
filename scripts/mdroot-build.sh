#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/mdroot-build.log"
TMP="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$TMP"
exec >"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
D="$DEV/scripts/make-chenfeng-adt.py"
cd "$HOME/UniXNU" || exit 1

cp -f "$D" "$TMP/adt.before-mdroot"
cp -f "$DEV/board.toml" "$TMP/board.toml.before-mdroot"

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

echo "=== board.toml: RAMDisk placeholder + rd=md0 ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
# ADT: ask for the plain RAMDisk placeholder instead of the packed one
t = t.replace('packed_data_ramdisk = true\n', 'packed_data_ramdisk = false\n', 1)
if 'data_ramdisk = true' not in t:
    t = t.replace('packed_data_ramdisk = false\n', 'packed_data_ramdisk = false\ndata_ramdisk = true\n', 1)
# kernel args: root on the memory device
if '"rd=md0"' not in t:
    t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "rd=md0",\n', 1)
t = re.sub(r'^entry_probe_[^\n]*\n', '', t, flags=re.M)
t = t.replace('panic_screen = false\n', 'panic_screen = true\n')
p.write_text(t)
print('data_ramdisk on, rd=md0 added')
PY
grep -nE 'packed_data_ramdisk|data_ramdisk|"rd=md0"|"cpus=1"|^panic_screen' "$DEV/board.toml"

echo
echo "=== payload $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/mdroot_payload.log" 2>&1
echo "payload rc=$?"
grep -n "data-ramdisk\|error:" "$TMP/mdroot_payload.log" | tail -4

echo
echo "=== does the ADT carry the placeholder? ==="
python3 - <<'PY'
import pathlib
adt = pathlib.Path('/home/sx/UniXNU/out/chenfeng/payload/stage/EFI/UniXNU/Payloads/kernel.macho.adt')
if adt.exists():
    blob = adt.read_bytes()
    print('  adt bytes:', len(blob))
    print('  RAMDisk   :', b'RAMDisk' in blob)
    print('  Packed    :', b'PackedRAMDisk' in blob)
    print('  memory-map:', b'memory-map' in blob)
else:
    print('  adt missing')
PY

echo
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-mdroot.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-mdroot.img"

echo
echo "=== revert board.toml + generator ==="
cp -f "$TMP/board.toml.before-mdroot" "$DEV/board.toml"
cp -f "$TMP/adt.before-mdroot" "$D"
echo "MDROOT_BUILD_DONE $(date)"
