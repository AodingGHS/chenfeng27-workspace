#!/usr/bin/env bash
# Audit the push state of every repository and the workspace root before "push everything".
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/push-audit.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0

echo "=== workspace root: git? ==="
git -C "$W" rev-parse --is-inside-work-tree 2>&1 | head -1

echo
echo "=== workspace root: top-level ==="
ls -la "$W" | awk 'NR>1 {print $5"\t"$9}' | head -80

echo
echo "=== sizes of the big candidates ==="
du -sh "$W"/* 2>/dev/null | sort -h | tail -25

echo
for repo in \
  "UniXNU-fork|$HOME/UniXNU-fork" \
  "UniXNU-sm8635-common|$W/device-repos/UniXNU-sm8635-common" \
  "UniXNU-chenfeng27|$W/device-repos/UniXNU-chenfeng27" \
  "UniXNU-chenfeng27-probe|$W/device-repos/UniXNU-chenfeng27-probe" ; do
  name="${repo%%|*}"; path="${repo##*|}"
  echo
  echo "======== $name ($path) ========"
  git -C "$path" rev-parse --is-inside-work-tree 2>/dev/null || { echo '  (not a git repo)'; continue; }
  echo "HEAD:      $(git -C "$path" rev-parse --short HEAD 2>/dev/null)"
  echo "upstream:  $(git -C "$path" rev-parse --abbrev-ref --symbolic-full-name @{u} 2>/dev/null || echo none)"
  echo "-- unpushed commits --"
  git -C "$path" log --oneline @{u}..HEAD 2>/dev/null || echo "  (no upstream / none)"
  echo "-- working tree --"
  git -C "$path" status --short 2>/dev/null | head -30
  echo "-- untracked (top 20) --"
  git -C "$path" ls-files --others --exclude-standard 2>/dev/null | head -20
done
echo
echo "PUSH_AUDIT_DONE"
