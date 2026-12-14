#!/usr/bin/env bash
# Gather the relationships needed for targeted, diff-based exports.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/audit-relationships.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0

echo "===== fork (AodingGHS/UniXNU): remotes and commits vs upstream ====="
F="$HOME/UniXNU-fork"
git -C "$F" remote -v
echo "-- all branches --"
git -C "$F" branch -a 2>/dev/null | head
echo "-- upstream tracking --"
git -C "$F" rev-parse --abbrev-ref @{u} 2>/dev/null || echo "none"
echo "-- commits on top of origin/upstream base --"
# find merge base with the upstream main if present
UP=$(git -C "$F" remote get-url upstream 2>/dev/null || echo "")
echo "upstream remote url: $UP"
if [ -n "$UP" ]; then
  git -C "$F" fetch -q upstream 2>&1 | tail -2
  BASE=$(git -C "$F" merge-base HEAD upstream/main 2>/dev/null || echo "?")
  echo "merge-base with upstream/main: $BASE"
  echo "-- commits since merge-base --"
  git -C "$F" log --oneline "$BASE"..HEAD 2>/dev/null
  echo "-- diffstat since merge-base --"
  git -C "$F" diff --stat "$BASE"..HEAD 2>/dev/null | tail -30
else
  echo "no upstream remote; checking origin/HEAD..HEAD"
  git -C "$F" log --oneline origin/main..HEAD 2>/dev/null
fi

echo
echo "===== probe vs chenfeng27 relationship ====="
P="$W/device-repos/UniXNU-chenfeng27-probe"
C="$W/device-repos/UniXNU-chenfeng27"
echo "-- probe remote --"; git -C "$P" remote -v | head -2
echo "-- chenfeng27 remote --"; git -C "$C" remote -v | head -2
echo "-- probe log --"; git -C "$P" log --oneline | head -12
echo "-- chenfeng27 log --"; git -C "$C" log --oneline | head -15
echo "-- shared ancestors? (try merge-base) --"
git -C "$P" fetch -q "$C" 2>&1 | tail -1
MB=$(git -C "$P" merge-base HEAD FETCH_HEAD 2>/dev/null || echo none)
echo "merge-base: $MB"

echo
echo "===== workspace top-level tree ====="
cd "$W"
find . -maxdepth 1 -mindepth 1 -not -name '.git' | sort | sed 's#^\./##'
echo
echo "===== workspace key dirs (2 levels) ====="
for d in ios27 scripts build-logs; do
  echo "-- $d --"
  find "$d" -maxdepth 2 -type f 2>/dev/null | sed "s#$d/##" | sort | head -40
done
echo "AUDIT_RELATIONSHIPS_DONE"
