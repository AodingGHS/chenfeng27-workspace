#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-kernel-build2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
KC="$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed"
cd "$HOME/UniXNU" || exit 1

echo "=== pass 1: kernel with the PMGR stub (no audit), iPad 21H461 cache $(date) ==="
unset CHENFENG_PMGR_FULL
rm -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$HOME/UniXNU/out/chenfeng/kernel/kernel.json"
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > /tmp/kcrumb2-k1.log 2>&1
echo "pass1 rc=$?"
tail -2 /tmp/kcrumb2-k1.log
grep -n "error:" /tmp/kcrumb2-k1.log | head -5

echo
echo "=== pass 2: real PMGR bridge (contract audit) $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > /tmp/kcrumb2-k2.log 2>&1
echo "pass2 rc=$?"
grep -n "PASS:\|Original executable differs\|Instruction contract changed\|error:" /tmp/kcrumb2-k2.log | tail -8
tail -2 /tmp/kcrumb2-k2.log
sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"

echo
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > /tmp/kcrumb2-payload.log 2>&1
echo "payload rc=$?"
tail -3 /tmp/kcrumb2-payload.log
python3 - <<'EOF'
import json, pathlib
p = pathlib.Path.home()/"UniXNU/out/chenfeng/payload/payload.json"
d = json.loads(p.read_text()) if p.is_file() else {}
print("payload kernel sha256:", d.get("payload_kernel_sha256"))
print("trust cache sha256   :", d.get("trust_cache_sha256"))
EOF

echo
echo "=== vendor_boot $(date) ==="
if [ -f "$HOME/UniXNU/out/chenfeng/payload/payload.img" ]; then
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-ipad-kcrumb.img" 2>&1 | tail -2
  sha256sum "$W/out/vendor_boot-chenfeng-ipad-kcrumb.img"
  ls -l "$W/out/vendor_boot-chenfeng-ipad-kcrumb.img"
else
  echo "no payload.img; skipped"
fi
echo "CRUMB_KERNEL_BUILD2_DONE $(date)"
