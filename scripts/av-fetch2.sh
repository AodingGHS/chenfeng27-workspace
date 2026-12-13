#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/av-fetch2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
R="$HOME/chenfeng-local/ios27/AvailabilityVersions"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
echo "=== configure remote ==="
git -C "$R" remote remove origin 2>/dev/null || true
git -C "$R" remote add origin https://github.com/apple-oss-distributions/AvailabilityVersions.git
git -C "$R" remote -v
echo
echo "=== fetch the pinned commit (240s timeout) ==="
timeout 240 git -C "$R" fetch --depth 1 origin 149b1777f3e8c2133042d8e188f72e3adf6a7110 2>&1 | tail -6
rc=$?
echo "fetch rc=$rc"
if [ $rc -ne 0 ]; then
  echo "=== fallback: fetch all tags/heads shallow, then look for the commit ==="
  timeout 240 git -C "$R" fetch --depth 1 origin 'refs/tags/*:refs/tags/*' 2>&1 | tail -4
  git -C "$R" cat-file -t 149b1777f3e8c2133042d8e188f72e3adf6a7110 2>&1 | head -2
fi
echo
echo "=== checkout ==="
git -C "$R" checkout -q FETCH_HEAD 2>&1 | tail -3 || true
git -C "$R" log -1 --format='HEAD %H%n  %s' 2>&1 | head -4
ls "$R" | head -12
echo "AV_FETCH2_DONE"
