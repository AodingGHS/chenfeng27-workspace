#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/stall-build.log"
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

cp -f "$D" "$TMP/adt.before-stall"
python3 - "$D" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
anchor = "    chosen = node('chosen', [\n"
assert anchor in t
prop = ("        # Diagnostic: PLATFORM_STALL_XNU_LOCATION_ARM_INIT | PLATFORM_STALL_XNU_ACTION_PANIC.\n"
        "        # arm_init's DEBUG block reads this from /chosen and panics there, which lets\n"
        "        # us see whether the panic screen can draw this early in the boot.\n"
        "        ('xnu_platform_stall', struct.pack('<Q', 0x81)),\n")
t = t.replace(anchor, anchor + prop, 1)
p.write_text(t)
print('added /chosen xnu_platform_stall = 0x81')
PY

echo "=== payload (panic screen on) $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/stall_payload.log" 2>&1
echo "payload rc=$?"
grep -n "patch-xnu-entry-probe\|error" "$TMP/stall_payload.log" | tail -3

echo
echo "=== vendor_boot $(date) ==="
if [ -f "$HOME/UniXNU/out/chenfeng/payload/payload.img" ]; then
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-ipad-stall.img" 2>&1 | tail -2
  sha256sum "$W/out/vendor_boot-chenfeng-ipad-stall.img"
fi

echo
echo "=== revert the generator change ==="
cp -f "$TMP/adt.before-stall" "$D"
grep -c xnu_platform_stall "$D" || echo "0 (reverted)"
echo "STALL_BUILD_DONE $(date)"
