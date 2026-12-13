#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/nopatch-payload.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV/board.toml" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "panic_screen = true" in s:
    s = s.replace("panic_screen = true", "panic_screen = false", 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("panic_screen disabled for this experiment")
else:
    print("panic_screen already false / not found")
PYEOF
grep -n "panic_screen" "$DEV/board.toml"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" -j 16 > /tmp/cf-payload2.log 2>&1
echo "rc=$?"
grep -n "patch-xnu-entry-probe\|seal-source" /tmp/cf-payload2.log | tail -4
tail -4 /tmp/cf-payload2.log
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
ls -l "$PL" 2>/dev/null
rm -f /tmp/nopatch-kernel.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/nopatch-kernel.macho
ls -l /tmp/nopatch-kernel.macho 2>/dev/null
cp -f /tmp/nopatch-kernel.macho "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" 2>/dev/null && echo "ESP updated with the unpatched sealed kernel"
echo "NOPATCH_PAYLOAD_DONE $(date)"
