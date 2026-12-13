#!/usr/bin/env bash
# Drop the giant `android_cts` project (not needed for recoveryimage), then resume sync.
set -eu

ROOT="$HOME/twrp"
WORK="/mnt/e/新建文件夹 (2)"
LOG="$WORK/build-logs/twrp-sync.log"

exec > >(tee -a "$LOG") 2>&1
echo "=== drop cts + resume $(date -Is) ==="

pkill -f 'repo sync' 2>/dev/null || true
pkill -f 'git fetch' 2>/dev/null || true
pkill -f 'git-remote-https' 2>/dev/null || true
pkill -f 'git index-pack' 2>/dev/null || true
sleep 2

cd "$ROOT"
# comment out the CTS project (keep patch idempotent and reversible)
sed -i 's#^\(\s*\)<project path="cts" name="android_cts"#\1<!-- dropped: <project path="cts" name="android_cts"#' .repo/manifests/twrp-default.xml
sed -i 's#name="android_cts" remote="TeamWin" revision="android-14"/>#name="android_cts" remote="TeamWin" revision="android-14"/> -->#' .repo/manifests/twrp-default.xml
grep -n 'android_cts' .repo/manifests/twrp-default.xml

export PATH="$HOME/bin:$PATH"
export REPO_URL="$HOME/git-repo-src"
export REPO_REV=master

repo sync -c -j8 --force-sync --no-clone-bundle --no-tags

mkdir -p device/xiaomi
rm -rf device/xiaomi/sm8650
cp -a "$WORK/twrp-device-tree" device/xiaomi/sm8650
echo "device tree:"; ls device/xiaomi/sm8650 | head

echo "=== sync done $(date -Is) ==="
du -sh "$ROOT" | tail -1
