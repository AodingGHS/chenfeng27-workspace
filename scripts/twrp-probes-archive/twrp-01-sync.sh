#!/usr/bin/env bash
# Sync TWRP manifest with two China-friendly workarounds:
#   * repo tool itself from a local copy of GerritCodeReview/git-repo (GitHub
#     tarball fetched on the Windows side, since gerrit.googlesource.com hangs)
#   * AOSP git remotes rewritten to the Tsinghua mirror
# Usage: twrp-01-sync.sh [branch]   (default: twrp-14)
set -eu

BRANCH="${1:-twrp-14}"
ROOT="$HOME/twrp"
WORK="/mnt/e/新建文件夹 (2)"
DEVSRC="$WORK/twrp-device-tree"
LOG="$WORK/build-logs/twrp-sync.log"

mkdir -p "$WORK/build-logs" "$HOME/bin"
exec > >(tee -a "$LOG") 2>&1
echo "=== sync start $(date -Is) branch=$BRANCH ==="

# --- repo tool: local clone source, so the launcher never touches googlesource
if [ ! -d "$HOME/git-repo-src/.git" ]; then
  ( cd "$HOME/git-repo-src" \
    && git init -q \
    && git add -A \
    && git -c user.name=local -c user.email=local@localhost commit -qm "git-repo snapshot" \
    && git branch -M master )
fi
# the launcher runs `git describe`, which needs an *annotated* tag
( cd "$HOME/git-repo-src" \
  && git -c user.name=local -c user.email=local@localhost tag -a v2.71 -m v2.71 -f >/dev/null 2>&1 )
( cd "$HOME/git-repo-src" && git describe HEAD >/dev/null 2>&1 || echo "WARN: describe still failing" )
if [ ! -x "$HOME/bin/repo" ]; then
  curl -fsSL https://storage.googleapis.com/git-repo-downloads/repo -o "$HOME/bin/repo" || \
  cp "$HOME/git-repo-src/repo" "$HOME/bin/repo"
  chmod +x "$HOME/bin/repo"
fi
export PATH="$HOME/bin:$PATH"
export REPO_URL="$HOME/git-repo-src"
export REPO_REV=master

mkdir -p "$ROOT"
cd "$ROOT"
rm -rf .repo                        # discard the failed bootstrap
repo init -u https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp.git \
          -b "$BRANCH" --depth=1 --no-clone-bundle --no-repo-verify

# --- AOSP -> Tsinghua mirror (gerrit.googlesource.com is unreachable here)
for f in .repo/manifests/*.xml; do
  sed -i 's#https://android.googlesource.com#https://mirrors.tuna.tsinghua.edu.cn/git/AOSP#g' "$f"
done
grep -ho 'fetch="[^"]*"' .repo/manifests/*.xml | sort -u

repo sync -c -j8 --force-sync --no-clone-bundle --no-tags

# --- device tree -> device/xiaomi/sm8650  (DEVICE_PATH inside the tree)
mkdir -p device/xiaomi
rm -rf device/xiaomi/sm8650
cp -a "$DEVSRC" device/xiaomi/sm8650
ls device/xiaomi/sm8650 | head

echo "=== sync done $(date -Is) ==="
du -sh "$ROOT" | tail -1
