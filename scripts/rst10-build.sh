#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/rst10-build.log"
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

cp -f "$DEV/board.toml" "$TMP/board.toml.before-reset"
python3 - "$DEV/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
add = 'entry_probe_reset_delay = 10   # stage-3 reset probe: SMC reset 10 s after the MMU goes on\n'
anchor = 'panic_screen = true\n'
assert anchor in t, 'panic_screen key not found'
if 'entry_probe_reset_delay' not in t:
    t = t.replace(anchor, anchor + add, 1)
    p.write_text(t)
    print('added entry_probe_reset_delay = 10')
else:
    print('key already present')
PY

echo "=== payload with the stage-3 reset probe $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/rst_payload.log" 2>&1
echo "payload rc=$?"
grep -n "patched\|stage 3\|stage 4\|not the kernel\|error" "$TMP/rst_payload.log" | tail -5

echo
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-rst10.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-rst10.img"

echo
echo "=== restore board.toml (drop the reset probe again) ==="
cp -f "$TMP/board.toml.before-reset" "$DEV/board.toml"
grep -c entry_probe_reset_delay "$DEV/board.toml" || echo "0 (restored)"
echo "RST10_BUILD_DONE $(date)"
