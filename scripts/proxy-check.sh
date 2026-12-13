#!/usr/bin/env bash
export LANG=C.UTF-8
GW=$(ip route | awk '/^default/ {print $3; exit}')
echo "gateway=$GW"
echo "=== https github via proxy ==="
curl -sS -o /dev/null -w '%{http_code} %{time_total}s\n' --max-time 25 -x "http://$GW:7890" https://github.com/ || echo "curl failed"
echo "=== git smart-http endpoint via proxy ==="
curl -sS -o /dev/null -w '%{http_code}\n' --max-time 25 -x "http://$GW:7890" \
  "https://github.com/UniXNU/UniXNU.git/info/refs?service=git-upload-pack" || echo "curl failed"
echo "=== existing remotes ==="
for d in UniXNU-chenfeng27 UniXNU-chenfeng27-probe; do
  echo "-- $d"
  git -C "/mnt/e/新建文件夹 (2)/device-repos/$d" remote -v
  git -C "/mnt/e/新建文件夹 (2)/device-repos/$d" branch --show-current
done
echo "PROXY_CHECK_DONE"
