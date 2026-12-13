#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/ipsw-fetch.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

cd "$HOME/UniXNU" || exit 1

echo "== feeds after the earlier fetch =="
du -sh out/feeds 2>/dev/null
ls out/feeds 2>/dev/null | head -10

echo "== ipsw fetch (board lists KernelCache/DeviceTree/StaticTrustCache/SystemTrustCache) =="
timeout 900 ./unixnu ipsw fetch -D "$HOME/UniXNU-peridot" 2>&1 | tail -20
echo "rc=$?"

echo "== where the extracted components landed =="
find "$HOME/UniXNU-peridot" out -maxdepth 4 -name "*KernelCache*" -o -maxdepth 4 -name "*kernelcache*" -o -maxdepth 4 -name "*TrustCache*" 2>/dev/null | head -20
du -sh "$HOME/UniXNU-peridot/build" 2>/dev/null
echo "IPSW_FETCH_DONE"
