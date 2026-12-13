#!/usr/bin/env bash
# Robust twrp-12.1 setup: clone the manifest repo locally first (with retries),
# then repo-init from that local path so the fragile proxy is only used for the
# project fetches themselves.
set -u

BRANCH="twrp-12.1"
ROOT="$HOME/twrp12"
MF="$HOME/twrp12-mf"
WORK="/mnt/e/新建文件夹 (2)"
LOG="$WORK/build-logs/twrp12-sync.log"
GH="https://ghfast.top/https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp"

mkdir -p "$WORK/build-logs" "$HOME/bin"
exec > >(tee -a "$LOG") 2>&1
echo "=== twrp-12.1 robust sync $(date -Is) ==="

export PATH="$HOME/bin:$PATH"
export REPO_URL="$HOME/git-repo-src"
export REPO_REV=master

# 1. manifest repo, local copy
if [ ! -d "$MF/.git" ]; then
  for i in 1 2 3 4 5; do
    rm -rf "$MF"
    echo "cloning manifest repo (attempt $i)"
    if git clone --depth 1 -b "$BRANCH" "$GH" "$MF" 2>&1 | tail -2; then
      [ -d "$MF/.git" ] && break
    fi
    sleep 10
  done
fi
if [ ! -d "$MF/.git" ]; then echo "manifest clone failed"; exit 1; fi
ls "$MF" | head -5

# 2. repo init from local manifest
rm -rf "$ROOT/.repo"
mkdir -p "$ROOT"
cd "$ROOT"
repo init -u "$MF" -b "$BRANCH" --depth=1 --no-clone-bundle --no-repo-verify

# 3. rewrite remotes
for f in .repo/manifests/*.xml; do
  sed -i \
    -e 's#https://android.googlesource.com#https://mirrors.tuna.tsinghua.edu.cn/git/AOSP#g' \
    -e 's#https://github.com#https://ghfast.top/https://github.com#g' \
    -e 's#https://ghfast.top/https://ghfast.top/#https://ghfast.top/#g' \
    "$f"
done
grep -ho 'fetch="[^"]*"' .repo/manifests/*.xml | sort -u

# 4. sync with retries
ok=0
for attempt in 1 2 3; do
  echo "--- sync attempt $attempt $(date -Is) ---"
  if repo sync -c -j8 --no-clone-bundle --no-tags; then ok=1; break; fi
  echo "retry with -j2 after failure"
  sleep 15
  if repo sync -c -j2 --no-clone-bundle --no-tags; then ok=1; break; fi
done
[ "$ok" = 1 ] || { echo "SYNC FAILED"; exit 1; }

mkdir -p device/xiaomi
rm -rf device/xiaomi/sm8650
cp -a "$WORK/twrp-device-tree" device/xiaomi/sm8650
echo "device tree:"; ls device/xiaomi/sm8650 | head -6
echo "=== twrp-12.1 sync ok $(date -Is) ==="
du -sh "$ROOT"
