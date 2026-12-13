#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp" || exit 0
  echo "time: $(date -Is)"
  echo "--- build/ dir ---"
  ls build/ 2>/dev/null
  echo "--- build/release ---"
  ls -la build/release/ 2>/dev/null | head
  echo "--- manifest refs to build/release ---"
  grep -n 'build/release' .repo/manifests/*.xml 2>/dev/null | head
  echo "--- release_config_map content present? ---"
  ls build/release/*.mk 2>/dev/null; head -20 build/release/release_config_map.mk 2>/dev/null
  echo "--- repo project for build/release ---"
  ls .repo/projects/build/ 2>/dev/null
} > "$OUT" 2>&1
