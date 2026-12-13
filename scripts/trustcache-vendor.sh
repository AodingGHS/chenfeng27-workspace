#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/trustcache-vendor.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
echo "== payload volume contents =="
MTOOLS_SKIP_CHECK=1 mdir -i "$PL" -/ :: 2>/dev/null | grep -i -E "trustcache|kernel.macho|unixnu.toml" | head -10
echo
echo "== ADT TrustCache entry =="
rm -f /tmp/tc.adt
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho.adt /tmp/tc.adt 2>/dev/null
python3 - <<'EOF'
import pathlib
data = pathlib.Path("/tmp/tc.adt").read_bytes()
print("adt size", len(data))
for key in (b"TrustCache", b"RAMDisk", b"amfi-only-platform-code"):
    print(key.decode(), data.find(key))
EOF

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$HOME/UniXNU-chenfeng" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$PL" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-xnu.img" 2>&1 | tail -4
ls -l "$W/out/vendor_boot-chenfeng-xnu.img" 2>/dev/null
echo "TRUSTCACHE_VENDOR_DONE $(date)"
