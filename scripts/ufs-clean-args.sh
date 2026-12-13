#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-clean-args.log"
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

echo "=== current kernel args (before) ==="
sed -n '/^kernel_args = \[/,/^\]/p' "$DEV/board.toml" | head -8
cp -f "$DEV/board.toml" "$TMP/board.toml.before-args"
cp -f "$D" "$TMP/adt.before-args"

echo "=== scrub every native-ufs-* / pmgr= / cpus= arg, then add the ones we want ==="
python3 - "$DEV/board.toml" "native-ufs-probe=10" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1]); wanted = sys.argv[2]
t = p.read_text()
# drop any args we manage, whatever order they were left in
t = re.sub(r'^  "(native-ufs-[^"]*|pmgr=[^"]*|cpus=[^"]*)",\n', '', t, flags=re.M)
# put ours at the front
t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "cpus=1",\n  "%s",\n' % wanted, 1)
p.write_text(t)
print('kernel args now:')
for line in t.splitlines():
    if '"cpus=' in line or '"native-ufs' in line or '"pmgr=' in line:
        print('  ', line.strip())
PY

echo "=== ADT zero values ==="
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

echo "=== payload + vendor_boot $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/p10c_payload.log" 2>&1
echo "payload rc=$?"
grep -h 'kernel args' "$TMP/p10c_payload.log" | cut -c1-160
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-ufsprobe10c.img" 2>&1 | tail -1
sha256sum "$W/out/vendor_boot-chenfeng-ipad-ufsprobe10c.img"

echo
echo "=== revert board.toml + generator ==="
cp -f "$TMP/board.toml.before-args" "$DEV/board.toml"
cp -f "$TMP/adt.before-args" "$D"
echo "UFS_CLEAN_ARGS_DONE $(date)"
