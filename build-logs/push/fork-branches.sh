#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/push/fork-branches.log"
exec >"$LOG" 2>&1
echo "fork branches at $(date -Iseconds)"
echo "=== AodingGHS/UniXNU branches (filtered) ==="
timeout 40 git ls-remote --heads https://github.com/AodingGHS/UniXNU.git 2>/dev/null | sed 's#.*refs/heads/##' | grep -iE 'chenfeng|main|sm8635|port|ios27' | head -20
echo
echo "=== total branches ==="
timeout 40 git ls-remote --heads https://github.com/AodingGHS/UniXNU.git 2>/dev/null | wc -l
echo
echo "=== ~/UniXNU: are the local changes already recorded in the workspace? ==="
cd "$W"
for p in zzzz-chenfeng-amfi zzzz-chenfeng-bringup zzzz-chenfeng-entry build-native-ufs; do
  echo "--- $p"
  grep -rl "$p" --include='*.sh' --include='*.md' --include='*.py' --include='*.json' . 2>/dev/null | grep -v '\.git/' | head -3
done
echo
echo "=== ~/UniXNU local diff stat (what would be committed) ==="
cd /home/sx/UniXNU
git diff --stat 2>/dev/null | tail -6
echo "untracked: $(git status --porcelain | grep -c '^??')"
echo "FORK_BRANCHES_DONE"
