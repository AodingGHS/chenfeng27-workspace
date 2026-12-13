#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/toolchain.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export HTTP_PROXY="$http_proxy" HTTPS_PROXY="$https_proxy"

echo "=== start $(date) ==="
echo "user=$(id -un) uid=$(id -u)"
cd /home/sx/UniXNU || exit 1
ls scripts/linux/ | head

echo "=== setup-toolchain.py (prefix /opt/unixnu-linux) ==="
python3 scripts/linux/setup-toolchain.py /opt/unixnu-linux 2>&1 | tail -80
echo "TOOLCHAIN_RC=${PIPESTATUS[0]}"
echo "=== done $(date) ==="
ls -la /opt/unixnu-linux 2>/dev/null | head
command -v lzfse || ls /opt/unixnu-linux/bin 2>/dev/null | head -20
echo "TOOLCHAIN_DONE"
