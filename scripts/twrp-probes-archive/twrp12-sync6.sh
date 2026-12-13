#!/usr/bin/env bash
# Drop the two legacy GCC-4.9 prebuilt projects (unused for a clang-only arm64
# recovery build) so the sync can converge, then resume.
set -u

ROOT="$HOME/twrp12"
WORK="/mnt/e/新建文件夹 (2)"
LOG="$WORK/build-logs/twrp12-sync.log"
GH="${1:-https://gh-proxy.com/https://github.com}"

mkdir -p "$WORK/build-logs"
exec > >(tee -a "$LOG") 2>&1
echo "=== skip legacy gcc + resume $(date -Is) ==="

pkill -f 'repo sync' 2>/dev/null || true
pkill -f 'git fetch' 2>/dev/null || true
pkill -f 'git-remote-https' 2>/dev/null || true
sleep 2

cd "$ROOT" || exit 1
mkdir -p .repo/local_manifests
cat > .repo/local_manifests/zz-skip-gcc.xml <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<manifest>
  <remove-project name="android_prebuilts_gcc_linux-x86_arm_arm-linux-androideabi-4.9" />
  <remove-project name="android_prebuilts_gcc_linux-x86_x86_x86_64-linux-android-4.9" />
  <remove-project name="android_prebuilts_gcc_linux-x86_aarch64_aarch64-linux-android-4.9" />
</manifest>
XML
cat .repo/local_manifests/zz-skip-gcc.xml | head -3

git config --global url."https://mirrors.tuna.tsinghua.edu.cn/git/AOSP".insteadOf "https://android.googlesource.com"
git config --global --get-regexp '^url\..*https://github' | awk '{print $1}' | while read -r k; do
  git config --global --unset "$k" 2>/dev/null || true
done
git config --global url."$GH".insteadOf "https://github.com"
echo "route: $GH"

export PATH="$HOME/bin:$PATH"
export REPO_URL="$HOME/git-repo-src"
export REPO_REV=master

ok=0
for attempt in 1 2 3 4; do
  echo "[$(date +%H:%M:%S)] sync attempt $attempt"
  if repo sync -c -j8 --no-clone-bundle --no-tags; then ok=1; break; fi
  sleep 5
done
[ "$ok" = 1 ] || { echo "SYNC FAILED"; exit 1; }

mkdir -p device/xiaomi
rm -rf device/xiaomi/sm8650
cp -a "$WORK/twrp-device-tree" device/xiaomi/sm8650
echo "effective projects: $(repo list | wc -l)"
echo "size: $(du -sh . | cut -f1)"
echo "=== sync ok $(date -Is) ==="
