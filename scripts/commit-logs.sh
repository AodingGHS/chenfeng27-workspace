#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/commit-logs.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
cd "$W"
git add build-logs/ci-macos/artifacts/ build-logs/sm8635/ios-27.0.1-24A446/ 2>/dev/null || true
git -c user.name=chenfeng27 -c user.email=chenfeng27@localhost commit -q -m \
  "logs: refresh the display-build CI artifacts and reports" 2>/dev/null || echo "nothing to commit"
git push origin main 2>&1 | tail -1
echo "workspace main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "device main: $(git -C "$W/device-repos/UniXNU-chenfeng27" ls-remote origin refs/heads/main | cut -f1)"
echo "COMMIT_LOGS_DONE"
