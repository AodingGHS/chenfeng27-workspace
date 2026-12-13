#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bsdinit-probe-build.log"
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

cp -f "$D" "$TMP/adt.before-bsd"
cp -f "$DEV/board.toml" "$TMP/board.toml.before-bsd"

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

echo
echo "=== board.toml: cpus=1 + reset before bsd_init ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if '"cpus=1"' not in t:
    t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "cpus=1",\n', 1)
t = t.replace('panic_screen = true\n', 'panic_screen = false\n', 1)
add = ('panic_screen = false\n'
       'entry_probe_reset_delay = 10\n'
       'entry_probe_reset_after = "_bsd_init"\n'
       'entry_probe_reset_in = "_kernel_bootstrap_thread"\n'
       'entry_probe_reset_before = true   # reset at the call site, before bsd_init runs\n')
t = t.replace('panic_screen = false\n', add, 1)
p.write_text(t)
print('probe: reset before _bsd_init in _kernel_bootstrap_thread')
PY
grep -E "^panic_screen|^entry_probe|\"cpus=1\"" "$DEV/board.toml"

echo
echo "=== payload $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/bsd_payload.log" 2>&1
echo "payload rc=$?"
grep -n "patch-xnu-entry-probe\|error:" "$TMP/bsd_payload.log" | tail -3

echo
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-pre-bsd.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-pre-bsd.img"

echo
echo "=== revert board.toml + generator ==="
cp -f "$TMP/board.toml.before-bsd" "$DEV/board.toml"
cp -f "$TMP/adt.before-bsd" "$D"
echo "BSD_PROBE_BUILD_DONE $(date)"
