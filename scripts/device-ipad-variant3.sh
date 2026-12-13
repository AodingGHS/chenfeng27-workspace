#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/device-ipad-variant3.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

# The PMGR contract audit is sensitive to the prelink layout; hold all three
# bring-up patches aside so the audit sees the layout it was calibrated for.
for p in zzzz-chenfeng-bringup zzzz-chenfeng-bzero; do
  mv -f "$HOME/UniXNU/patches/xnu/$p.patch" "/tmp/$p.patch.disabled" 2>/dev/null
done
echo "patches set aside:"; ls "$HOME/UniXNU/patches/xnu/" | grep zzzz || echo "  (none active)"

rm -rf "$HOME/UniXNU/out/chenfeng/tree" && echo "tree removed"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed" --skip-preflight -j 16 > /tmp/div3-k.log 2>&1
echo "kernel rc=$?"
grep -n "Original executable differs\|PASS:\|error:" /tmp/div3-k.log | tail -6
tail -2 /tmp/div3-k.log
if [ -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.json" ]; then
  python3 - <<'EOF'
import json, pathlib
p = pathlib.Path.home()/"UniXNU/out/chenfeng/kernel/kernel.json"
r = json.loads(p.read_text())
print("kernel.json mtime:", p.stat().st_mtime)
print("modules:", len({e["module"] for e in r["extents"]}))
EOF
  sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
fi
echo "DEVICE_IPAD_VARIANT3_KERNEL_DONE $(date)"
