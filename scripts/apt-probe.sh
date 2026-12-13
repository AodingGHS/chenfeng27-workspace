#!/usr/bin/env bash
export LANG=C.UTF-8
export DEBIAN_FRONTEND=noninteractive
LOG="/mnt/e/新建文件夹 (2)/build-logs/apt.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

echo "== user: $(id -u) $(whoami)"
echo "== current sources =="
cat /etc/apt/sources.list.d/ubuntu.sources 2>/dev/null | head -30

echo "== speed test =="
curl -sS -o /dev/null -w "archive.ubuntu.com %{http_code} %{speed_download} B/s\n" --max-time 15 http://archive.ubuntu.com/ubuntu/dists/noble/Release || echo "archive FAIL"
curl -sS -o /dev/null -w "mirrors.tuna      %{http_code} %{speed_download} B/s\n" --max-time 15 https://mirrors.tuna.tsinghua.edu.cn/ubuntu/dists/noble/Release || echo "tuna FAIL"
