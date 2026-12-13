#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/os-profiles.log"
exec >"$LOG" 2>&1
echo "=== os profiles tree ==="
find /home/sx/UniXNU/profiles/os -maxdepth 2 | head -30
echo
echo "=== ipados 17.7.11 files ==="
for f in /home/sx/UniXNU/profiles/os/ipados-17.7.11-21H461/*; do
  echo "--- $f ---"
  head -50 "$f"
done
echo "OS_PROFILES_DONE"
