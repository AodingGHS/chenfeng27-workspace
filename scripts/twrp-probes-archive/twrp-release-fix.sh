#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp" || exit 0
  echo "time: $(date -Is)"
  echo "--- build projects in manifest ---"
  grep -n 'name="platform/build' .repo/manifests/*.xml 2>/dev/null | head
  echo "--- build/release present? ---"
  ls build/release 2>/dev/null | head -5
  if [ ! -f build/release/release_config_map.mk ]; then
    echo "cloning platform/build/release from Tsinghua ..."
    git clone --depth 1 https://mirrors.tuna.tsinghua.edu.cn/git/AOSP/platform/build/release build/release 2>&1 | tail -2
  fi
  echo "--- releases declared ---"
  grep -ho 'declare-release-config,[^)]*' build/release/release_config_map.mk 2>/dev/null | head -10
  grep -ho 'declare-release-config,\s*[a-z_0-9]*' build/release/release_config_map.mk 2>/dev/null | head
} > "$OUT" 2>&1
