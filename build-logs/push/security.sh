#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
cd "$W"
echo "=== sensitive-pattern scan over untracked files to be committed ==="
# device serial + common sensitive markers
grep -rlI '<device-serial>' $(cat /tmp/untracked.txt) 2>/dev/null | head -10
echo "--- serial occurrences (count) ---"
grep -rlI '<device-serial>' $(cat /tmp/untracked.txt) 2>/dev/null | wc -l
echo
echo "--- private keys / tokens ---"
grep -rlI -E 'BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY|ghp_[A-Za-z0-9]{20,}|github_pat_' $(cat /tmp/untracked.txt) 2>/dev/null | head -10
echo
echo "--- apple/closed source markers (img4/irecovery snags) ---"
grep -rlI -E 'IMG4|irecovery|checkm8|kbag' $(cat /tmp/untracked.txt) 2>/dev/null | head -10
echo
echo "=== .gitignore current ==="
cat .gitignore
echo
echo "=== tracked file count / repo size ==="
git ls-files | wc -l
du -sh .git 2>/dev/null
echo
echo "=== existing tracked build logs sample ==="
git ls-files 'build-logs/*' | head -8
git ls-files 'dist/*' 2>/dev/null | head -5
