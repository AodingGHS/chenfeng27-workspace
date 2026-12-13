#!/usr/bin/env bash
# Stage C: IPSW components -> XNU kernel -> payload. Runs after the toolchain exists.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/stage-c.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export PIP_INDEX_URL="https://pypi.tuna.tsinghua.edu.cn/simple"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux

echo "===== stage C start $(date) ====="
command -v lzfse || export PATH="/opt/unixnu-linux/bin:$PATH"
command -v lzfse || echo "WARN: lzfse still missing"

cd "$HOME/UniXNU" || exit 1
DEV="$HOME/UniXNU-chenfeng"

echo "===== 1. ipsw fetch ====="
./unixnu ipsw fetch -D "$DEV" 2>&1 | tail -15
echo "IPSW_RC=${PIPESTATUS[0]}"

echo "===== 2. build kernel ====="
time ./unixnu build kernel -D "$DEV" -j 16 2>&1 | tail -60
echo "KERNEL_RC=${PIPESTATUS[0]}"

echo "===== 3. build payload ====="
time ./unixnu build payload -D "$DEV" -j 16 2>&1 | tail -40
echo "PAYLOAD_RC=${PIPESTATUS[0]}"

echo "===== where things landed ====="
find "$HOME/UniXNU/out" -maxdepth 6 -name "kernel.macho*" -o -maxdepth 6 -name "*.img" 2>/dev/null | head -20
du -sh "$HOME/UniXNU/out" 2>/dev/null
echo "===== stage C end $(date) ====="
