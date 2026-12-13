#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/pre-ml-build.log"
TMP="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$TMP"
exec >"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1

cp -f "$DEV/board.toml" "$TMP/board.toml.before-preml"
python3 - "$DEV/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
t = t.replace('panic_screen = true\n', 'panic_screen = false\n', 1)
add = ('panic_screen = false\n'
       'entry_probe_reset_delay = 10\n'
       'entry_probe_reset_after = "_ml_parse_cpu_topology"\n'
       'entry_probe_reset_in = "_arm_init"\n'
       'entry_probe_reset_before = true   # reset AT the call site, without calling it\n')
t = t.replace('panic_screen = false\n', add, 1)
p.write_text(t)
print('probe: reset before _ml_parse_cpu_topology')
PY

echo "=== payload $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/preml_payload.log" 2>&1
echo "payload rc=$?"
grep -n "patch-xnu-entry-probe\|call(s) to\|error" "$TMP/preml_payload.log" | tail -3

echo
echo "=== vendor_boot $(date) ==="
if [ -f "$HOME/UniXNU/out/chenfeng/payload/payload.img" ]; then
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-ipad-pre-ml.img" 2>&1 | tail -2
  sha256sum "$W/out/vendor_boot-chenfeng-ipad-pre-ml.img"
fi

echo
echo "=== restore board.toml ==="
cp -f "$TMP/board.toml.before-preml" "$DEV/board.toml"
grep -E "^panic_screen|^entry_probe" "$DEV/board.toml"
echo "PRE_ML_BUILD_DONE $(date)"
