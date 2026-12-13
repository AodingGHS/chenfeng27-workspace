#!/usr/bin/env bash
# Drop the accidentally committed bytecode and ignore it from now on.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-clean.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
for d in UniXNU-chenfeng27-probe UniXNU-chenfeng27; do
  cd "$W/device-repos/$d" || exit 1
  git rm -r -q --cached scripts/__pycache__ 2>/dev/null || true
  rm -rf scripts/__pycache__
  if ! grep -q '__pycache__' .gitignore; then
    printf '\n__pycache__/\n*.pyc\n' >> .gitignore
  fi
  git add -A
  if git diff --cached --quiet; then
    echo "$d: nothing to clean"
  else
    git commit -q -m "chore: keep Python bytecode out of the repository"
    git push origin HEAD:main 2>&1 | tail -2
  fi
  echo "$d files:"; git ls-files | sed 's/^/  /'
  echo "$d main: $(git ls-remote origin refs/heads/main | cut -f1)"
  echo
done
echo "PROBE_CLEAN_DONE"
