#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-source.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

D="$HOME/UniXNU/drivers/DarwinBoot"
echo "== files =="
ls "$D" 2>/dev/null | head -12
echo
echo "== search for the refusal message =="
grep -rn "Compromised\|boot refused\|firmware retained" "$D" 2>/dev/null | head -10
echo
echo "== trust cache handling =="
grep -rn "trustcache\|TrustCache\|trust-cache" "$D" 2>/dev/null | head -20
echo "DARWINBOOT_SOURCE_DONE"
