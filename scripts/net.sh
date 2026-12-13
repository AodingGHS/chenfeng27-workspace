#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/net.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
echo "gateway: $GW"
for P in "http://$GW:7890" "socks5h://$GW:7890" "http://127.0.0.1:7890"; do
  echo "--- proxy $P ---"
  curl -sS -o /dev/null -w "  github %{http_code} %{time_total}s\n" --max-time 15 -x "$P" https://github.com/ || echo "  FAIL"
done
echo "--- dns ---"
getent hosts github.com || echo "dns FAIL"
echo "--- direct with host resolution ---"
curl -sS -o /dev/null -w "  direct %{http_code} %{time_total}s\n" --max-time 10 https://api.github.com/ || echo "  FAIL"
