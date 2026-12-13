#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/prelink-roots.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV/board.toml" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old = "roots = []"
new = ('roots = [\n'
       '  "com.apple.driver.AppleARMPlatform",\n'
       '  "com.apple.filesystems.apfs",\n'
       ']')
if old in s:
    s = s.replace(old, new, 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("roots set")
else:
    print("roots already set")
PYEOF
sed -n '/^\[kernel.prelink\]/,/^\[firmware\]/p' "$DEV/board.toml"

echo "== rebuild $(date) =="
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
time ./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -40
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/" 2>/dev/null
echo "PRELINK_ROOTS_DONE $(date)"
