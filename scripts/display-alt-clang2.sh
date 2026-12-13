#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/display-alt-clang2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== patch the repo script (tree copies from here) =="
R="$HOME/UniXNU/scripts/build-arm-driver.py"
python3 - "$R" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "UNIXNU_ALT_CLANG" not in s:
    needle = "subprocess.run(command"
    idx = s.index(needle)
    line_start = s.rindex("\n", 0, idx) + 1
    inject = ("alt = __import__('os').environ.get('UNIXNU_ALT_CLANG')\n"
              "if alt:\n"
              "    command[0] = alt\n")
    s = s[:line_start] + inject + s[line_start:]
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("repo script patched")
else:
    print("repo script already patched")
PYEOF

echo "== record args (what flags the object is compiled with) =="
python3 - <<'EOF'
import json, pathlib
p = pathlib.Path.home() / "UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/iokit/DEVELOPMENT/IOPlatformExpert.cpo.json"
record = json.loads(p.read_text().strip().rstrip(","))
args = record["arguments"]
print("compiler:", args[0])
print("file    :", record["file"])
print("flags   :", " ".join(a for a in args[1:] if a.startswith("-"))[:900])
EOF

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
export UNIXNU_ALT_CLANG=/usr/bin/clang-21
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "== kernel with clang-21 for archives $(date) =="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -25
echo "KERNEL_RC=${PIPESTATUS[0]}"
grep -c "clang-24\|clang-21" "$HOME/UniXNU/out/chenfeng/logs/archive-06-build-arm-driver.log" 2>/dev/null
echo "DISPLAY_ALT_CLANG2_DONE $(date)"
