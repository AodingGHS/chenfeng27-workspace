#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-zeros2-build.log"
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

cp -f "$D" "$TMP/adt.before-zeros2"

python3 - "$D" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
subs = {
    "('cluster-type', b'P' if performance else b'E'),":
        "('cluster-type', struct.pack('<I', 0)),",
    "('l2-cache-id', struct.pack('<I', cluster)),":
        "('l2-cache-id', struct.pack('<I', 0)),",
    "('l2-cache-size', struct.pack('<I', 0x200000)),":
        "('l2-cache-size', struct.pack('<I', 0)),",
    "('l2-access-penalty', struct.pack('<I', 0x1e)),":
        "('l2-access-penalty', struct.pack('<I', 0)),",
}
for old, new in subs.items():
    assert old in t, old
    t = t.replace(old, new, 1)
p.write_text(t)
print('ADT: cluster-type 4-byte 0, cache ids/sizes and penalty zeroed')
PY

echo "=== payload (panic screen on, no reset probe) $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/zeros2_payload.log" 2>&1
echo "payload rc=$?"
grep -n "patch-xnu-entry-probe\|error" "$TMP/zeros2_payload.log" | tail -3

echo
echo "=== vendor_boot $(date) ==="
if [ -f "$HOME/UniXNU/out/chenfeng/payload/payload.img" ]; then
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-ipad-zeros2.img" 2>&1 | tail -2
  sha256sum "$W/out/vendor_boot-chenfeng-ipad-zeros2.img"
fi

echo
echo "=== revert generator ==="
cp -f "$TMP/adt.before-zeros2" "$D"
echo "ADT_ZEROS2_BUILD_DONE $(date)"
