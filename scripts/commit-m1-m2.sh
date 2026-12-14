#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/commit-m1-m2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
DEV="$W/device-repos/UniXNU-chenfeng27"
cd "$DEV"
git add scripts/fileset-reference-logged.py scripts/build-platform-sleep-stub.py
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27: anchor the fileset-reference log path and fail loudly when the ArmCpu archive is missing"
git push origin main 2>&1 | tail -1
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"

echo
echo "=== doc encodings ==="
for f in "$DEV/CI.md" "$W/device-repos/UniXNU-sm8635-common/README.md"; do
  echo "-- $f --"
  file "$f"
done
echo "COMMIT_M1_M2_DONE"
