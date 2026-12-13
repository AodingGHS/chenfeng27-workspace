#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/payload-adt-fix2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV/board.toml" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
# drop the block I inserted (it duplicated the section's own key)
s = s.replace('[payload.adt]\n# 8 GiB, the ADT script cap (256 MiB..8 GiB, 2 MiB aligned).\nowned_memory_size = "0x200000000"\n', '', 1)
# the real key of [payload.adt]
s = s.replace('owned_memory_size = "0x380000000"',
              'owned_memory_size = "0x200000000"   # 8 GiB: ADT cap (256 MiB..8 GiB)')
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("deduplicated")
PYEOF
echo "== [payload.adt] now =="
sed -n '/^\[payload.adt\]/,/^\[\[bootimg.dtb_node\]\]/p' "$DEV/board.toml"
echo "== key count =="
grep -c "owned_memory_size" "$DEV/board.toml"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "== build payload $(date) =="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" -j 16 2>&1 | tail -25
echo "PAYLOAD_RC=${PIPESTATUS[0]}"
find "$HOME/UniXNU/out/chenfeng" -maxdepth 3 \( -name "*.img" -o -name "boot.json" \) 2>/dev/null | head
ls -l "$HOME/UniXNU/out/chenfeng/payload" 2>/dev/null
echo "PAYLOAD_ADT_FIX2_DONE $(date)"
