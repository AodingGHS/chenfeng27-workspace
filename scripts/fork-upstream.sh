#!/usr/bin/env bash
# Find the fork's upstream base so the audit can export a diff relative to it.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fork-upstream.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
F="$HOME/UniXNU-fork"

echo "-- fork parent repo (from GitHub API) --"
"$GH" api repos/AodingGHS/UniXNU --jq '.parent.full_name // .source.full_name // "(none)"' 2>&1
echo "-- fork full name --"
"$GH" api repos/AodingGHS/UniXNU --jq '.full_name' 2>&1
echo "-- fork git log (oldest first, first 6) --"
git -C "$F" log --oneline --reverse | head -6
echo "-- fork HEAD --"
git -C "$F" rev-parse HEAD
echo "-- try to fetch upstream UniXNU/UniXNU --"
git -C "$F" remote remove upstream 2>/dev/null || true
git -C "$F" remote add upstream https://github.com/UniXNU/UniXNU.git 2>&1
git -C "$F" fetch -q upstream 2>&1 | tail -3
UP_HEAD=$(git -C "$F" rev-parse upstream/main 2>/dev/null || git -C "$F" rev-parse upstream/master 2>/dev/null || echo none)
echo "upstream HEAD: $UP_HEAD"
MB=$(git -C "$F" merge-base HEAD "$UP_HEAD" 2>/dev/null || echo none)
echo "merge-base: $MB"
echo "-- commits on fork not in upstream --"
git -C "$F" log --oneline "$MB"..HEAD 2>/dev/null
echo "-- files changed vs upstream (diffstat) --"
git -C "$F" diff --stat "$MB"..HEAD 2>/dev/null | tail -40
echo "FORK_UPSTREAM_DONE"
