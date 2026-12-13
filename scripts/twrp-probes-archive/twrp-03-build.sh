#!/usr/bin/env bash
# Build twrp_chenfeng recovery image.
# NOTE: no `set -u` — AOSP's envsetup.sh references $TOP before defining it.

ROOT="$HOME/twrp"
WORK="/mnt/e/新建文件夹 (2)"
LOG="$WORK/build-logs/twrp-build.log"

mkdir -p "$WORK/build-logs"
cd "$ROOT"
exec > >(tee -a "$LOG") 2>&1
echo "=== build start $(date -Is) ==="
echo "python: $(python3 -V 2>&1)"
echo "java:   $(java -version 2>&1 | head -1)"

export LC_ALL=C
export USE_CCACHE=1
export CCACHE_DIR="$HOME/.ccache"
export CCACHE_EXEC="$(command -v ccache || true)"
export _JAVA_OPTIONS=-Xmx4g
ccache -M 30G >/dev/null 2>&1 || true

source build/envsetup.sh
# AOSP 14 lunch format is <product>-<release>-<variant>; the release config we
# cloned (android14-qpr3-release) declares exactly one release: ap2a.
LUNCH="${LUNCH:-twrp_chenfeng-ap2a-eng}"
lunch "$LUNCH"
get_build_var TARGET_PRODUCT
get_build_var TARGET_RELEASE

JOBS="${JOBS:-6}"
echo "building recoveryimage with -j$JOBS"
m -j"$JOBS" recoveryimage

OUT="out/target/product/sm8650"
ls -l "$OUT/recovery.img" || exit 1
cp -f "$OUT/recovery.img" "$WORK/out/twrp-chenfeng.img"
sha256sum "$WORK/out/twrp-chenfeng.img"
echo "=== build done $(date -Is) ==="
