#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ipsw-progress.log"
exec >"$LOG" 2>&1
for i in 1 2 3 4 5 6; do
  SIZE=$(stat -c%s /home/sx/UniXNU/out/ipsw/iPad_Pro_HFR_17.7.11_21H461_Restore.ipsw 2>/dev/null || echo 0)
  echo "$(date +%H:%M:%S) size=$SIZE"
  sleep 20
done
echo "IPSW_PROGRESS_DONE"
