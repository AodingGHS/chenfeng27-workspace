#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp" || exit 0
  echo "time: $(date -Is)"
  echo "--- release_config_map.mk head ---"
  sed -n '1,40p' build/release/release_config_map.mk 2>/dev/null
  echo "--- grep trunk ---"
  grep -n 'trunk' build/release/release_config_map.mk 2>/dev/null | head -5
  echo "--- full lunch output ---"
  source build/envsetup.sh >/dev/null 2>&1
  lunch twrp_chenfeng-trunk_staging-eng 2>&1 | head -30
} > "$OUT" 2>&1
