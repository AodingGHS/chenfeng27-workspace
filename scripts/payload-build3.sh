#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/payload-build3.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV/board.toml" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
before = s
s = s.replace('  "native-ufs-root=1",\n', '')
s = s.replace('"native-ufs-root=1",', '')
if s != before:
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("native-ufs-root dropped (no native UFS driver in this kernel)")
else:
    print("native-ufs-root not present")
PYEOF
grep -n "native-ufs-root\|pmgr" "$DEV/board.toml" | head -5

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "== build payload $(date) =="
./unixnu build payload -D "$DEV" -j 16 2>&1 | tail -25
echo "PAYLOAD_RC=${PIPESTATUS[0]}"
find "$HOME/UniXNU/out/chenfeng" -maxdepth 3 -name "*.img" -o -maxdepth 3 -name "*.json" 2>/dev/null | head -10
ls -l "$HOME/UniXNU/out/chenfeng/payload" 2>/dev/null
echo "PAYLOAD_BUILD3_DONE $(date)"
