#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/cpus1-build.log"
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

cp -f "$D" "$TMP/adt.before-cpus1"
cp -f "$DEV/board.toml" "$TMP/board.toml.before-cpus1"

echo "=== ADT: zero values ==="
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
echo "=== board.toml: boot one CPU only ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if '"cpus=1"' not in t:
    anchor = 'kernel_args = [\n'
    assert anchor in t
    t = t.replace(anchor, anchor + '  "cpus=1",\n', 1)
    p.write_text(t)
    print('added cpus=1 to the kernel args')
else:
    print('cpus=1 already present')
PY
sed -n '/^kernel_args = \[/,/^\]/p' "$DEV/board.toml" | head -6

echo
echo "=== payload (kernel unchanged) $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/c1_payload.log" 2>&1
echo "payload rc=$?"
tail -2 "$TMP/c1_payload.log"

echo
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-cpus1.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-cpus1.img"

echo
echo "=== revert board.toml and the generator ==="
cp -f "$TMP/board.toml.before-cpus1" "$DEV/board.toml"
cp -f "$TMP/adt.before-cpus1" "$D"
grep -c 'cpus=1' "$DEV/board.toml" || true
echo "CPUS1_BUILD_DONE $(date)"
