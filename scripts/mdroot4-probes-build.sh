#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/mdroot4-probes-build.log"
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

cp -f "$D" "$TMP/adt.before-probes"
cp -f "$DEV/board.toml" "$TMP/board.toml.before-probes"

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

build_one () {
  SYM="$1"; SLUG="$2"
  echo
  echo "=== $SLUG: reset before $SYM ==="
  cp -f "$TMP/board.toml.before-probes" "$DEV/board.toml"
  python3 - "$DEV/board.toml" "$SYM" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1]); sym = sys.argv[2]
t = p.read_text()
t = t.replace('packed_data_ramdisk = true\n', 'packed_data_ramdisk = false\nboot_ramdisk = true\n', 1)
if '"rd=md0"' not in t:
    t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "rd=md0",\n', 1)
t = re.sub(r'^entry_probe_[^\n]*\n', '', t, flags=re.M)
t = t.replace('panic_screen = true\n', 'panic_screen = false\n')
add = ('panic_screen = false\n'
       'entry_probe_reset_delay = 10\n'
       'entry_probe_reset_after = "%s"\n'
       'entry_probe_reset_in = "_bsd_init"\n'
       'entry_probe_reset_before = true\n') % sym
t = t.replace('panic_screen = false\n', add, 1)
p.write_text(t)
print('board.toml: probe before', sym)
PY
  export CHENFENG_PMGR_FULL=1
  ./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
    --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/${SLUG}_payload.log" 2>&1
  echo "payload rc=$?"
  grep -n "has .* call\|patch-xnu-entry-probe" "$TMP/${SLUG}_payload.log" | tail -2
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-ipad-$SLUG.img" 2>&1 | tail -1
  sha256sum "$W/out/vendor_boot-chenfeng-ipad-$SLUG.img"
}

build_one "_IOSecureBSDRoot"  "mdroot4-iosroot"
build_one "_load_init_program" "mdroot4-loadinit"

echo
echo "=== revert board.toml + generator ==="
cp -f "$TMP/board.toml.before-probes" "$DEV/board.toml"
cp -f "$TMP/adt.before-probes" "$D"
grep -E '^entry_probe|^panic_screen|^boot_ramdisk|^packed_data_ramdisk' "$DEV/board.toml" || true
echo "MDROOT4_PROBES_DONE $(date)"
