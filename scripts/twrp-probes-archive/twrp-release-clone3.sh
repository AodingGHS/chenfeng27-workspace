#!/usr/bin/env bash
set -u
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp" || exit 0
  echo "time: $(date -Is)"
  rm -rf build/release
  git clone --depth 1 -b android14-qpr3-release \
    https://mirrors.tuna.tsinghua.edu.cn/git/AOSP/platform/build/release build/release 2>&1 | tail -2
  echo "--- files ---"
  ls build/release 2>/dev/null | head -6
  echo "--- map head ---"
  sed -n '1,25p' build/release/release_config_map.mk 2>/dev/null
  echo "--- declared release names ---"
  grep -hoE 'declare-release-config,\s*[A-Za-z0-9_]+' build/release/release_config_map.mk 2>/dev/null | sed -E 's/.*,[[:space:]]*//' | sort -u | head -20
} > "$OUT" 2>&1
