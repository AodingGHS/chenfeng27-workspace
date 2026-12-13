#!/usr/bin/env bash
# Turn both scaffold directories into git repositories with one clean commit each.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/device-repo-git.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

init_repo() {
  local dir="$1" msg="$2"
  cd "$W/device-repos/$dir" || exit 1
  if [ ! -d .git ]; then
    git init -q -b main .
  fi
  git config user.name "chenfeng27 scaffold"
  git config user.email "scaffold@chenfeng27.local"
  git add -A
  if git diff --cached --quiet; then
    echo "$dir: nothing to commit"
  else
    git commit -q -m "$msg"
    echo "$dir: committed"
  fi
  echo "--- $dir ---"
  git log --oneline -3
  echo "files: $(git ls-files | wc -l), size: $(du -sh .git | cut -f1)"
  echo
}

init_repo UniXNU-chenfeng27 "chenfeng27: minimal iOS 27.0.1 arm64e device skeleton (SM8635 feed pending)" 
init_repo UniXNU-chenfeng27-probe "chenfeng27-probe: diagnostic arm64e skeleton on the SM8550 common SoC"

echo "=== tracked files (probe) ==="
cd "$W/device-repos/UniXNU-chenfeng27-probe" && git ls-files
echo
echo "=== status ==="
git status --short
echo "DEVICE_REPO_GIT_DONE"
