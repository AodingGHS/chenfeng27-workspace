#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-adtmin-build.log"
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

echo "=== the ADT the payload will carry $(date) ==="
python3 "$DEV/scripts/make-chenfeng-adt.py" --output "$TMP/kernel.macho.adt" \
  --dram-size 0x200000000 --owned-memory-size 0x200000000 --chip-id 8015 \
  --cpu-regs 0,0x100,0x200,0x300,0x400,0x500,0x600,0x700 --psci-method smc \
  --trust-cache
dtc -I dtb -O dts "$TMP/kernel.macho.adt" 2>/dev/null | sed -n '/cpus {/,/^\t};/p' | head -40

echo
echo "=== payload $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/am_payload.log" 2>&1
echo "payload rc=$?"
grep -n "patched\|not the kernel\|error" "$TMP/am_payload.log" | tail -5
tail -2 "$TMP/am_payload.log"
python3 - <<'EOF'
import json, pathlib
d = json.loads((pathlib.Path.home()/"UniXNU/out/chenfeng/payload/payload.json").read_text())
print("payload kernel sha256:", d.get("payload_kernel_sha256"))
EOF

echo
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-adtmin.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-adtmin.img"
ls -l "$W/out/vendor_boot-chenfeng-ipad-adtmin.img"
echo "CRUMB_ADTMIN_BUILD_DONE $(date)"
