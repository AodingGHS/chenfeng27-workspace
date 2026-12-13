#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ipad-trust-fetch.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== ipsw fetch trust caches for 21H461 $(date) ==="
./unixnu ipsw fetch StaticTrustCache "Cryptex1,SystemTrustCache" -D "$HOME/UniXNU-chenfeng" 2>&1 | tail -6
echo "rc=$?"
ls -l "$HOME/UniXNU/out/ipsw/21H461/" | head -10
echo "IPAD_TRUST_FETCH_DONE $(date)"
