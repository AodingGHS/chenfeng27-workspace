#!/usr/bin/env bash
# twrp-12.1, but route git through working mirrors via `url.<base>.insteadOf`
# (so manifests stay pristine and the route can be switched between retries).
set -u

BRANCH="twrp-12.1"
ROOT="$HOME/twrp12"
WORK="/mnt/e/新建文件夹 (2)"
LOG="$WORK/build-logs/twrp12-sync.log"
TSU="https://mirrors.tuna.tsinghua.edu.cn/git/AOSP"
GH_CANDIDATES=(
  "https://github.com"
  "https://gh-proxy.com/https://github.com"
  "https://gitclone.com/github.com"
  "https://ghfast.top/https://github.com"
)

mkdir -p "$WORK/build-logs" "$HOME/bin"
exec > >(tee -a "$LOG") 2>&1
echo "=== twrp-12.1 sync (insteadOf) $(date -Is) ==="

export PATH="$HOME/bin:$PATH"
export REPO_URL="$HOME/git-repo-src"
export REPO_REV=master

pick_gh() {
  for b in "${GH_CANDIDATES[@]}"; do
    if timeout 20 git ls-remote "$b/minimal-manifest-twrp/platform_manifest_twrp_aosp" >/dev/null 2>&1; then
      echo "$b"; return 0
    fi
  done
  return 1
}

set_routes() {
  local gh="$1"
  git config --global --replace-all url."$TSU".insteadOf "https://android.googlesource.com"
  # drop previous github rewrites, then add the selected one
  git config --global --get-regexp '^url\..*github' | awk '{print $1}' | while read -r k; do
    git config --global --unset "$k" 2>/dev/null || true
  done
  git config --global url."$gh".insteadOf "https://github.com"
  echo "github route: $gh"
}

GH="$(pick_gh)" || { echo "no working github route"; exit 1; }
set_routes "$GH"

mkdir -p "$ROOT"
cd "$ROOT"
rm -rf .repo
for i in 1 2 3; do
  echo "--- repo init attempt $i $(date -Is) ---"
  if repo init -u https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp.git \
       -b "$BRANCH" --depth=1 --no-clone-bundle --no-repo-verify; then break; fi
  GH="$(pick_gh)" || exit 1
  set_routes "$GH"
  sleep 5
done
[ -f .repo/manifest.xml ] || { echo "init failed"; exit 1; }

ok=0
for attempt in 1 2 3 4 5 6; do
  echo "--- repo sync attempt $attempt $(date -Is) ---"
  if repo sync -c -j8 --no-clone-bundle --no-tags; then ok=1; break; fi
  GH="$(pick_gh)" && set_routes "$GH"
  echo "retry"
  sleep 10
done
[ "$ok" = 1 ] || { echo "SYNC FAILED"; exit 1; }

mkdir -p device/xiaomi
rm -rf device/xiaomi/sm8650
cp -a "$WORK/twrp-device-tree" device/xiaomi/sm8650
echo "device tree:"; ls device/xiaomi/sm8650 | head -6
echo "=== twrp-12.1 sync ok $(date -Is) ==="
du -sh "$ROOT"
