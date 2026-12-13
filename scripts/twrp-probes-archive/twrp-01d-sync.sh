#!/usr/bin/env bash
# The interrupted first attempts left half-cloned TeamWin projects, so repo kept
# using plain `git fetch` (full history, ~1 GB per repo). Wipe those partial
# clones and let repo re-clone them shallow (repo.depth=1 already set).
set -eu

ROOT="$HOME/twrp"
WORK="/mnt/e/新建文件夹 (2)"
LOG="$WORK/build-logs/twrp-sync.log"

exec > >(tee -a "$LOG") 2>&1
echo "=== shallow re-clone of github projects $(date -Is) ==="

pkill -f 'repo sync' 2>/dev/null || true
pkill -f 'git fetch' 2>/dev/null || true
pkill -f 'git-remote-https' 2>/dev/null || true
pkill -f 'git index-pack' 2>/dev/null || true
sleep 2

cd "$ROOT"
git -C .repo/manifests.git config --get repo.depth
rm -rf .repo/projects/TeamWin .repo/projects/LineageOS \
       .repo/project-objects/TeamWin .repo/project-objects/LineageOS
rm -rf .repo/project-objects/android_*.git .repo/project-objects/external_magisk-prebuilt.git 2>/dev/null || true

export PATH="$HOME/bin:$PATH"
export REPO_URL="$HOME/git-repo-src"
export REPO_REV=master

repo sync -c -j8 --no-clone-bundle --no-tags

echo "=== sync done $(date -Is) ==="
du -sh "$ROOT" | tail -1
