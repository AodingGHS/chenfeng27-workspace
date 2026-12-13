#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/kernel-build.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux

DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1

echo "===== pin the real kernelcache hash ====="
python3 - "$DEV/board.toml" <<'EOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
s = s.replace('kernelcache_sha256 = ""   # filled in after the first fetch (see STATUS.md)',
              'kernelcache_sha256 = "2ec297bac95bcba01046fd0148e97e7e5885c05a6c18827f39f534ba375c1221"')
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("pin set")
EOF
grep -n "kernelcache_sha256" "$DEV/board.toml"

echo "===== build kernel $(date) ====="
time ./unixnu build kernel -D "$DEV" -j 16 2>&1 | tail -120
echo "KERNEL_RC=${PIPESTATUS[0]}"
echo "===== done $(date) ====="
find "$HOME/UniXNU/out" -maxdepth 8 -name "kernel.macho" -o -maxdepth 8 -name "kernel.macho.adt" 2>/dev/null | head
du -sh "$HOME/UniXNU/out" 2>/dev/null
