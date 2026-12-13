#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/tree-script-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

S="$HOME/UniXNU/out/chenfeng/tree/scripts/build-arm-driver.py"
echo "== patch the tree script: alternate compiler + drop sanitizer flags =="
python3 - "$S" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "UNIXNU_ALT_CLANG" not in s:
    needle = "subprocess.run(command"
    idx = s.index(needle)
    line_start = s.rindex("\n", 0, idx) + 1
    inject = ("alt = __import__('os').environ.get('UNIXNU_ALT_CLANG')\n"
              "if alt:\n"
              "    command[0] = alt\n"
              "command = [c for c in command if not c.startswith('-fsanitize')]\n"
              "print('ARCHIVE-COMPILER', command[0], flush=True)\n")
    s = s[:line_start] + inject + s[line_start:]
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("tree script patched")
else:
    print("already patched")
PYEOF
grep -n "ARCHIVE-COMPILER\|UNIXNU_ALT_CLANG" "$S" | head -5

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
export UNIXNU_ALT_CLANG=/usr/bin/clang-21
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "== kernel $(date) =="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -20
echo "KERNEL_RC=${PIPESTATUS[0]}"
echo "== compiler actually used =="
grep -m2 "ARCHIVE-COMPILER" "$HOME/UniXNU/out/chenfeng/logs/"*.log 2>/dev/null | head -3
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "TREE_SCRIPT_PATCH_DONE $(date)"
