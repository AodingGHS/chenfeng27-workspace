#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/mdroot2-build.log"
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

cp -f "$D" "$TMP/adt.before-mdroot2"
cp -f "$DEV/board.toml" "$TMP/board.toml.before-mdroot2"

echo "=== ADT: zero CPU values + a fixed /chosen/memory-map RAMDisk ==="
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

# add a memory-map child under /chosen whose RAMDisk points at the boot ramdisk
anchor = "chosen = node('chosen', ["
assert anchor in t
inject = (
    "# chenfeng bring-up: the vendor_boot ramdisk (the UniXNU payload image, FAT32)\n"
    "# is loaded at this physical address.  Describing it as a RAMDisk makes the\n"
    "# kernel create /dev/md0 backed by it, so `rd=md0` can mount it as the root\n"
    "# volume and the boot can move past the root-device wait.\n"
    "RAMDISK_BASE = 0x2000000\n"
    "RAMDISK_BYTES = 0x4000000\n"
    "memory_map = node('memory-map', [('RAMDisk', struct.pack('<QQ', RAMDISK_BASE, RAMDISK_BYTES))])\n"
)
t = t.replace(anchor, inject + anchor, 1)
# append the child to the chosen node's child list
old_children = "], [chosen, defaults, options, cpus, psci, arm_io, buttons, product])"
new_children = "], [chosen, defaults, options, cpus, psci, arm_io, buttons, product, memory_map])"
assert old_children in t, 'root children list not found'
t = t.replace(old_children, new_children, 1)
p.write_text(t)
print('ADT: /chosen/memory-map RAMDisk = 0x2000000 + 0x4000000')
PY

echo "=== board.toml: rd=md0, cpus=1, panic screen ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if '"rd=md0"' not in t:
    t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "rd=md0",\n', 1)
t = re.sub(r'^entry_probe_[^\n]*\n', '', t, flags=re.M)
t = t.replace('panic_screen = false\n', 'panic_screen = true\n')
p.write_text(t)
print('rd=md0 in place')
PY

echo
echo "=== payload $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/md2_payload.log" 2>&1
echo "payload rc=$?"
grep -n "make-chenfeng-adt\|error:" "$TMP/md2_payload.log" | tail -3

echo
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-mdroot2.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-mdroot2.img"

echo
echo "=== revert board.toml + generator ==="
cp -f "$TMP/board.toml.before-mdroot2" "$DEV/board.toml"
cp -f "$TMP/adt.before-mdroot2" "$D"
echo "MDROOT2_BUILD_DONE $(date)"
