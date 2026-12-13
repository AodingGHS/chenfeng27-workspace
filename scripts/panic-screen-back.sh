#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/panic-screen-back.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV/board.toml" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "panic_screen = false" in s:
    s = s.replace("panic_screen = false", "panic_screen = true", 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("panic_screen re-enabled: the payload pipeline patches and then seals")
else:
    print("panic_screen already true")
PYEOF
grep -n "panic_screen" "$DEV/board.toml"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" -j 16 > /tmp/cf-ps.log 2>&1
echo "payload rc=$?"
grep -n "patch-xnu-entry-probe\|seal-source" /tmp/cf-ps.log | tail -3
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
rm -f /tmp/ps-k.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/ps-k.macho 2>/dev/null
ls -l /tmp/ps-k.macho 2>/dev/null
cp -f /tmp/ps-k.macho "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" 2>/dev/null && echo "ESP updated (patched + sealed)"
echo "PANIC_SCREEN_BACK_DONE $(date)"
