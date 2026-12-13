#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/payload-build6.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV/board.toml" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "[payload.adt]" not in s:
    s = s.replace('\ntool = "scripts/make-chenfeng-adt.py"',
                  '\n# ADT generation (kernel.macho.adt): the hardware description the kernel reads.\n[payload.adt]\ntool = "scripts/make-chenfeng-adt.py"', 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("[payload.adt] header restored")
else:
    print("[payload.adt] already present")
PYEOF
grep -n "^\[" "$DEV/board.toml"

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
echo "PAYLOAD_BUILD6_DONE $(date)"
