#!/usr/bin/env bash
# Build twrp_chenfeng from the twrp-12.1 tree.
# No `set -u` (envsetup.sh reads $TOP before setting it).
ROOT="$HOME/twrp12"
WORK="/mnt/e/新建文件夹 (2)"
LOG="$WORK/build-logs/twrp12-build.log"

mkdir -p "$WORK/build-logs"
cd "$ROOT" || exit 1
exec > >(tee -a "$LOG") 2>&1
echo "=== twrp-12.1 build start $(date -Is) ==="
echo "python: $(python3 -V 2>&1)"
echo "java:   $(java -version 2>&1 | head -1)"

export LC_ALL=C
# refresh the device tree from the workspace copy (keeps fixes in one place)
rm -rf "$ROOT/device/xiaomi/sm8650"
mkdir -p "$ROOT/device/xiaomi"
cp -a "$WORK/twrp-device-tree" "$ROOT/device/xiaomi/sm8650"
grep -c 'BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES' "$ROOT/device/xiaomi/sm8650/BoardConfig.mk"
# ccache refuses to write in this WSL setup ("Read-only file system"), so build
# without it; correctness first, speed second.
unset CCACHE_DIR CCACHE_EXEC CCACHE_COMPILERCHECK
export USE_CCACHE=0
export _JAVA_OPTIONS=-Xmx4g
export ALLOW_MISSING_DEPENDENCIES=true
ccache -M 30G >/dev/null 2>&1 || true

source build/envsetup.sh
lunch twrp_chenfeng-eng

JOBS="${JOBS:-6}"
echo "building recoveryimage with -j$JOBS"
m -j"$JOBS" recoveryimage

OUT="out/target/product/sm8650"
ls -l "$OUT/recovery.img" || exit 1
cp -f "$OUT/recovery.img" "$WORK/out/twrp-chenfeng-12.1.img"
sha256sum "$WORK/out/twrp-chenfeng-12.1.img"
echo "=== twrp-12.1 build done $(date -Is) ==="
