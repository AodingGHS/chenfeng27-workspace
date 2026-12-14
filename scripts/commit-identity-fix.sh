#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/commit-identity-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0

cd "$W"
git add ios27/check_ci_identity.py
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "ios27: allow the prelink roots/extra_args mechanism keys in the identity assertion"
git push origin main 2>&1 | tail -1
echo "workspace main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "COMMIT_IDENTITY_FIX_DONE"
