#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/mdroot3-build.log"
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
P="$HOME/UniXNU/out/chenfeng/tree/scripts/unixnu/payload.py"
cd "$HOME/UniXNU" || exit 1

cp -f "$P" "$TMP/payload.py.before-bootramdisk"
cp -f "$D" "$TMP/adt.before-mdroot3"
cp -f "$DEV/board.toml" "$TMP/board.toml.before-mdroot3"

echo "=== payload.py: allow --data-ramdisk without a scratch data seed ==="
python3 - "$P" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = """        if data:
            command.append('--packed-data-ramdisk' if adt.get('packed_data_ramdisk') else '--data-ramdisk')"""
new = """        if data:
            command.append('--packed-data-ramdisk' if adt.get('packed_data_ramdisk') else '--data-ramdisk')
        elif adt.get('boot_ramdisk'):
            # chenfeng bring-up: describe the boot ramdisk itself (the FAT32 payload
            # image the loader copies into the window) as /chosen/memory-map/RAMDisk,
            # so the kernel creates /dev/md0 and `rd=md0` can mount it as the root.
            command.append('--data-ramdisk')"""
assert old in t, 'flag site not found'
p.write_text(t.replace(old, new, 1))
print('payload.py: --data-ramdisk can be requested with [payload.adt] boot_ramdisk')
PY

echo "=== ADT: zero CPU values ==="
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

echo "=== board.toml: boot_ramdisk + rd=md0 + cpus=1 + panic screen ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'boot_ramdisk = true' not in t:
    t = t.replace('packed_data_ramdisk = true\n', 'packed_data_ramdisk = false\nboot_ramdisk = true\n', 1)
if '"rd=md0"' not in t:
    t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "rd=md0",\n', 1)
t = re.sub(r'^entry_probe_[^\n]*\n', '', t, flags=re.M)
t = t.replace('panic_screen = false\n', 'panic_screen = true\n')
p.write_text(t)
print('board.toml updated')
PY
grep -nE 'packed_data_ramdisk|boot_ramdisk|"rd=md0"|^panic_screen' "$DEV/board.toml"

echo
echo "=== payload $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/md3_payload.log" 2>&1
echo "payload rc=$?"
grep -n "make-chenfeng-adt\|error:" "$TMP/md3_payload.log" | tail -3

echo
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-mdroot3.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-mdroot3.img"

echo
echo "=== revert board.toml + generator (keep the payload.py hook) ==="
cp -f "$TMP/board.toml.before-mdroot3" "$DEV/board.toml"
cp -f "$TMP/adt.before-mdroot3" "$D"
echo "MDROOT3_BUILD_DONE $(date)"
