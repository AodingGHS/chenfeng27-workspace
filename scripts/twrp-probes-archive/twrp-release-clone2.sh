#!/usr/bin/env bash
set -u
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp" || exit 0
  echo "time: $(date -Is)"
  echo "--- current file ---"
  ls -l build/release/release_config_map.mk 2>/dev/null
  wc -l build/release/release_config_map.mk 2>/dev/null
  echo "--- force clone android-14.0.0_r1 ---"
  rm -rf build/release
  git clone --depth 1 -b android-14.0.0_r1 \
    https://mirrors.tuna.tsinghua.edu.cn/git/AOSP/platform/build/release build/release 2>&1 | tail -3
  echo "--- files ---"
  ls build/release 2>/dev/null | head -8
  echo "--- declared releases ---"
  grep -ho 'declare-release-config,\s*[a-zA-Z0-9_]*' build/release/release_config_map.mk 2>/dev/null | sed 's/.*,[[:space:]]*//' | sort -u | head -20
  echo "--- first lines ---"
  sed -n '1,30p' build/release/release_config_map.mk 2>/dev/null
} > "$OUT" 2>&1
