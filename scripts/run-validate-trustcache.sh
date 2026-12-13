#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/trustcache-validate.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

TC="$HOME/UniXNU/out/ipsw/20H392/087-86698-044.dmg.trustcache"
python3 "$W/scripts/validate-trustcache.py" "$TC"
echo "rc=$?"
echo "TRUSTCACHE_VALIDATE_DONE"
