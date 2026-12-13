#!/usr/bin/env bash
# Resume the TWRP sync with working China routes:
#   AOSP     -> mirrors.tuna.tsinghua.edu.cn/git/AOSP
#   GitHub   -> ghfast.top proxy (plain github git fetch stalls here)
# Keeps the already-fetched .repo objects; never deletes .repo.
set -eu

BRANCH="${1:-twrp-14}"
ROOT="$HOME/twrp"
WORK="/mnt/e/新建文件夹 (2)"
DEVSRC="$WORK/twrp-device-tree"
LOG="$WORK/build-logs/twrp-sync.log"

mkdir -p "$WORK/build-logs" "$HOME/bin"
exec > >(tee -a "$LOG") 2>&1
echo "=== resume sync $(date -Is) branch=$BRANCH ==="

export PATH="$HOME/bin:$PATH"
export REPO_URL="$HOME/git-repo-src"
export REPO_REV=master

cd "$ROOT"
if [ ! -d .repo ]; then
  repo init -u https://ghfast.top/https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp.git \
            -b "$BRANCH" --depth=1 --no-clone-bundle --no-repo-verify
fi

# Route every remote through something that actually works from this network.
for f in .repo/manifests/*.xml; do
  sed -i \
    -e 's#https://android.googlesource.com#https://mirrors.tuna.tsinghua.edu.cn/git/AOSP#g' \
    -e 's#https://github.com#https://ghfast.top/https://github.com#g' \
    -e 's#https://ghfast.top/https://ghfast.top/#https://ghfast.top/#g' \
    "$f"
done
grep -ho 'fetch="[^"]*"' .repo/manifests/*.xml | sort -u

repo sync -c -j8 --force-sync --no-clone-bundle --no-tags

mkdir -p device/xiaomi
rm -rf device/xiaomi/sm8650
cp -a "$DEVSRC" device/xiaomi/sm8650
echo "device tree:"; ls device/xiaomi/sm8650 | head

echo "=== resume sync done $(date -Is) ==="
du -sh "$ROOT" | tail -1
