#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/display-clang21.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

L="$HOME/chenfeng-local"
echo "== copy the scripts dir so we can patch one file =="
rm -rf "$L/scripts"
cp -r "$HOME/UniXNU/out/chenfeng/tree/scripts" "$L/scripts"

echo "== let build-arm-driver.py take an alternate compiler =="
python3 - "$L/scripts/build-arm-driver.py" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "UNIXNU_ALT_CLANG" not in s:
    anchor = "command = []\n"
    s = s.replace(anchor, anchor, 1)
    # insert the override right before the subprocess call
    needle = "subprocess.run(command"
    if needle in s:
        idx = s.index(needle)
        # find the start of that line
        line_start = s.rindex("\n", 0, idx) + 1
        inject = ("alt = __import__('os').environ.get('UNIXNU_ALT_CLANG')\n"
                  "if alt:\n"
                  "    command[0] = alt\n")
        s = s[:line_start] + inject + s[line_start:]
        open(p, "w", encoding="utf-8", newline="\n").write(s)
        print("override injected")
    else:
        print("subprocess.run not found")
else:
    print("already patched")
PYEOF
grep -n "UNIXNU_ALT_CLANG" "$L/scripts/build-arm-driver.py"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
export UNIXNU_ALT_CLANG=/usr/bin/clang
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "== kernel with clang-21 for the display archive $(date) =="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$L/drivers" --local-scripts "$L/scripts" -j 16 2>&1 | tail -25
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "DISPLAY_CLANG21_DONE $(date)"
