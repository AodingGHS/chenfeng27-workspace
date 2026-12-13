#!/usr/bin/env bash
# Converge the TWRP sync:
#   * the manifest repo's own remote must also go through the proxy
#   * ghfast.top rate-limits parallel fetches (HTTP 429), so sync serially (-j2)
#     and retry the whole sync a few times
set -u

ROOT="$HOME/twrp"
WORK="/mnt/e/新建文件夹 (2)"
LOG="$WORK/build-logs/twrp-sync.log"
PROXY="https://ghfast.top/https://github.com"

exec > >(tee -a "$LOG") 2>&1
echo "=== converge sync $(date -Is) ==="

cd "$ROOT"
# 1. manifest project remote -> proxy
git -C .repo/manifests.git remote set-url origin "$PROXY/minimal-manifest-twrp/platform_manifest_twrp_aosp.git" 2>/dev/null || \
  git -C .repo/manifests.git remote add origin "$PROXY/minimal-manifest-twrp/platform_manifest_twrp_aosp.git"
git -C .repo/manifests.git config --get remote.origin.url

# 2. retry loop
export PATH="$HOME/bin:$PATH"
export REPO_URL="$HOME/git-repo-src"
export REPO_REV=master

ok=0
for attempt in 1 2 3 4 5 6; do
  echo "--- attempt $attempt $(date -Is) ---"
  if repo sync -c -j2 --no-clone-bundle --no-tags; then ok=1; break; fi
  echo "attempt $attempt failed; sleeping 20s"
  sleep 20
done

if [ "$ok" != 1 ]; then
  echo "SYNC FAILED after retries"
  exit 1
fi

# 3. device tree
mkdir -p device/xiaomi
rm -rf device/xiaomi/sm8650
cp -a "$WORK/twrp-device-tree" device/xiaomi/sm8650
echo "device tree:"; ls device/xiaomi/sm8650 | head
echo "=== sync ok $(date -Is) ==="
du -sh "$ROOT" | tail -1
