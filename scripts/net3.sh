#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/net3.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
echo "gateway: $GW"
for i in 1 2 3; do
  printf 'attempt %d: ' $i
  curl -sS -o /dev/null -w "%{http_code} %{time_total}s\n" --max-time 8 -x "http://$GW:7890" https://github.com/ || echo FAIL
  sleep 2
done
echo "--- git via proxy ---"
GIT_SSL_NO_VERIFY=1 timeout 40 git -c http.proxy="http://$GW:7890" ls-remote --heads https://github.com/Project-Silicium/Mu-Silicium.git main 2>&1 | head -3
echo "exit=$?"
