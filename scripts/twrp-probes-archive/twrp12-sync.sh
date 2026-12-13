#!/usr/bin/env bash
# Second attempt at a buildable tree: twrp-12.1 (the branch TWRP 3.7.1 is built
# from, and the one these community device trees target). No starlark release
# configs, plain `lunch twrp_chenfeng-eng`.
set -u

BRANCH="twrp-12.1"
ROOT="$HOME/twrp12"
WORK="/mnt/e/新建文件夹 (2)"
LOG="$WORK/build-logs/twrp12-sync.log"

mkdir -p "$WORK/build-logs" "$HOME/bin"
exec > >(tee -a "$LOG") 2>&1
echo "=== twrp-12.1 sync $(date -Is) ==="

export PATH="$HOME/bin:$PATH"
export REPO_URL="$HOME/git-repo-src"
export REPO_REV=master

mkdir -p "$ROOT"
cd "$ROOT"
if [ ! -d .repo ]; then
  repo init -u https://ghfast.top/https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp.git \
            -b "$BRANCH" --depth=1 --no-clone-bundle --no-repo-verify
fi

for f in .repo/manifests/*.xml; do
  sed -i \
    -e 's#https://android.googlesource.com#https://mirrors.tuna.tsinghua.edu.cn/git/AOSP#g' \
    -e 's#https://github.com#https://ghfast.top/https://github.com#g' \
    -e 's#https://ghfast.top/https://ghfast.top/#https://ghfast.top/#g' \
    "$f"
done
git -C .repo/manifests.git remote set-url origin \
  "https://ghfast.top/https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp.git" 2>/dev/null || true
grep -ho 'fetch="[^"]*"' .repo/manifests/*.xml | sort -u

ok=0
for attempt in 1 2 3 4; do
  echo "--- attempt $attempt $(date -Is) ---"
  if repo sync -c -j8 --no-clone-bundle --no-tags; then ok=1; break; fi
  echo "attempt $attempt failed; retrying with -j2"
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
