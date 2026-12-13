#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp" || exit 0
  echo "time: $(date -Is)"
  echo "--- build/release ---"
  ls build/release 2>/dev/null | head -8
  echo "--- releases ---"
  grep -ho 'declare-release-config, *[a-z0-9_]*' build/release/release_config_map.mk 2>/dev/null | sort -u | head -20
  echo "--- try lunch trunk_staging ---"
  source build/envsetup.sh >/dev/null 2>&1
  lunch twrp_chenfeng-trunk_staging-eng 2>&1 | tail -5
  echo "TARGET_PRODUCT=$(get_build_var TARGET_PRODUCT 2>/dev/null)"
  echo "TARGET_RELEASE=$(get_build_var TARGET_RELEASE 2>/dev/null)"
} > "$OUT" 2>&1
