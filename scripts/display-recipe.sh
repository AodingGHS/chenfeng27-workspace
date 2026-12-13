#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/display-recipe.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
mkdir -p "$DEV/scripts"
cp "$W/chenfeng-mu/scripts/make-display-archive.py" "$DEV/scripts/make-display-archive.py"
echo "== recipe installed in the device repo =="
ls -l "$DEV/scripts/make-display-archive.py"

echo "== add it to [kernel] archives (after the other archives, before the link) =="
python3 - "$DEV/board.toml" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "make-display-archive.py" not in s:
    s = s.replace('  "build-arm-driver.py ArmCpu",',
                  '  "build-arm-driver.py ArmCpu",\n'
                  '  # framebuffer console: hand-built because the shipped recipes are\n'
                  '  # stale and the toolchain clang crashes on the legacy source\n'
                  '  "make-display-archive.py",')
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("archive entry added")
else:
    print("already present")
PYEOF
sed -n '/^\[kernel\]/,/^\[kernel.prelink\]/p' "$DEV/board.toml"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "== kernel $(date) =="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -25
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "DISPLAY_RECIPE_DONE $(date)"
