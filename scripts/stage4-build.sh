#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/stage4-build.log"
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

cp -f "$DEV/board.toml" "$TMP/board.toml.before-stage4"
python3 - "$DEV/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
t = t.replace('panic_screen = true\n', 'panic_screen = false\n', 1)
add = ('panic_screen = false\n'
       'entry_probe_reset_delay = 10   # stage 4: SMC reset 10 s after the call below returns\n'
       'entry_probe_reset_after = "_PE_init_platform"\n'
       'entry_probe_reset_in = "_arm_init"\n')
t = t.replace('panic_screen = false\n', add, 1)
p.write_text(t)
print('stage-4 reset after PE_init_platform in _arm_init')
PY

echo "=== payload $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/s4_payload.log" 2>&1
echo "payload rc=$?"
grep -n "patch-xnu-entry-probe\|stage 4\|call #\|error" "$TMP/s4_payload.log" | tail -4

echo
echo "=== vendor_boot $(date) ==="
if [ -f "$HOME/UniXNU/out/chenfeng/payload/payload.img" ]; then
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-ipad-s4pe.img" 2>&1 | tail -2
  sha256sum "$W/out/vendor_boot-chenfeng-ipad-s4pe.img"
fi

echo
echo "=== restore board.toml ==="
cp -f "$TMP/board.toml.before-stage4" "$DEV/board.toml"
grep -E "^panic_screen|^entry_probe" "$DEV/board.toml"
echo "STAGE4_BUILD_DONE $(date)"
