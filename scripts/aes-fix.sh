#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/aes-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

REPO="$HOME/UniXNU-qemu"
cat > "$REPO/scripts/build-software-aes.sh" <<'SH'
#!/usr/bin/env bash
# The AES object of build-arm-driver.py lands in build/native-aes, while the
# kernel link and build-native-aes-bindings.py expect build/software-aes.
# Normalise the layout, then bind.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mkdir -p "$ROOT/build/software-aes"
if [ -f "$ROOT/build/native-aes/NativeAES.o" ]; then
  cp -f "$ROOT/build/native-aes/NativeAES.o" "$ROOT/build/software-aes/NativeAES.o"
fi
test -f "$ROOT/build/software-aes/NativeAES.o"
python3 "$ROOT/scripts/build-native-aes-bindings.py" --objects-dir "$ROOT/build/software-aes"
SH
chmod +x "$REPO/scripts/build-software-aes.sh"
echo "wrapper written"

python3 - "$REPO/board.toml" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "build-software-aes.sh" not in s:
    s = s.replace('  "build-native-aes-bindings.py",', '  "build-software-aes.sh",')
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("board.toml: archive entry switched")
PYEOF
sed -n '/^archives = \[/,/^\]/p' "$REPO/board.toml"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== build $(date) ==="
./unixnu build kernel -D "$REPO" -j 16 > /tmp/qemu-build4.log 2>&1
echo "rc=$?"
grep -n "== kernel: archive" /tmp/qemu-build4.log | head -15
echo "== failures =="
grep -n -i "failed\|error:\|symbol(s) not found\|Traceback" /tmp/qemu-build4.log | head -15
echo "== tail =="
tail -12 /tmp/qemu-build4.log
ls -l "$HOME/UniXNU/out/qemu/kernel/kernel.macho" 2>/dev/null
echo "AES_FIX_DONE $(date)"
