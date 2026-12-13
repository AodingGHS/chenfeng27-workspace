#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/final-rebuild.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV/board.toml" <<'PYEOF'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
s = re.sub(r'early_security_init = "[^"]*"\n', "", s, count=1)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("early_security_init removed (the experiment did not change the outcome)")
PYEOF
grep -n "early_security_init" "$DEV/board.toml" || echo "no early_security_init line"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/final-k.log 2>&1
echo "kernel rc=$?"
tail -2 /tmp/final-k.log
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" --trust-cache "$W/out/chenfeng-trust.bundle" -j 16 > /tmp/final-p.log 2>&1
echo "payload rc=$?"
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$PL" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-xnu.img" 2>&1 | tail -2
ls -l "$W/out/vendor_boot-chenfeng-xnu.img" 2>/dev/null
sha256sum "$W/out/vendor_boot-chenfeng-xnu.img" | cut -c1-32
echo "FINAL_REBUILD_DONE $(date)"
