#!/usr/bin/env bash
# AOSP 14's release_config.mk needs build/release/*.mk, which the TWRP manifest
# does not carry. Clone the matching AOSP 14 release branch from the Tsinghua
# mirror and report the release names it declares.
set -u
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp" || exit 0
  echo "time: $(date -Is)"
  echo "--- TeamWin build revision ---"
  grep -n 'android_build' .repo/manifests/twrp-default.xml | head -3
  echo "--- existing build/release branch ---"
  git -C build/release rev-parse --abbrev-ref HEAD 2>/dev/null || echo "(no git)"
  if [ ! -f build/release/release_config_map.mk ]; then
    rm -rf build/release
    git clone --depth 1 -b android-14.0.0_r1 \
      https://mirrors.tuna.tsinghua.edu.cn/git/AOSP/platform/build/release build/release 2>&1 | tail -3
  fi
  echo "--- files ---"
  ls build/release | head -6
  echo "--- declared releases ---"
  grep -ho 'declare-release-config,\s*[a-zA-Z0-9_]*' build/release/release_config_map.mk 2>/dev/null | sed 's/.*,\s*//' | sort -u | head -20
  echo "--- trunk refs ---"
  grep -n 'trunk_staging' build/release/release_config_map.mk 2>/dev/null | head -3
} > "$OUT" 2>&1
