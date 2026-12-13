#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/trim-archives.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV/board.toml" <<'PYEOF'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
start = s.index("[kernel]\n")
end = s.index("[kernel.prelink]")
block = '''[kernel]
defconfig = "chenfeng_defconfig"
# Archive scripts run before the link. Only the recipes that exist in the
# assembled tree of this UniXNU revision, and only what a first boot needs:
# the kernel core, crypto and the Apple device-tree platform expert. The
# native UFS / display / GPU recipes come back once the entry is proven.
archives = [
  "build-libpthread-kernel.py",
  "build-corecrypto-14.py",
  "build-corecrypto-14.py --namespace",
  "build-arm-driver.py ArmDTPlatform",
  "build-arm-driver.py ArmCpu",
]

'''
s = s[:start] + block + s[end:]
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("archives trimmed")
PYEOF
sed -n '/^\[kernel\]/,/^\[kernel.prelink\]/p' "$DEV/board.toml"

echo "== rerun kernel build =="
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
time ./unixnu build kernel -D "$DEV" -j 16 2>&1 | tail -80
echo "KERNEL_RC=${PIPESTATUS[0]}"
echo "TRIM_AND_BUILD_DONE $(date)"
