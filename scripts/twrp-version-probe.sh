#!/usr/bin/env bash
R=/tmp/twrp-check/root
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  echo "--- twrp version strings in recovery binary ---"
  grep -aoE 'TWRP[ _-]?[0-9]+\.[0-9]+(\.[0-9]+)?[^"]{0,20}' "$R/system/bin/recovery" 2>/dev/null | sort -u | head -5
  grep -aoE '[0-9]+\.[0-9]+\.[0-9]+_[0-9]+' "$R/system/bin/recovery" 2>/dev/null | sort -u | head -5
  echo "--- prop.default ---"
  grep -aE 'twrp|made_by|ro.build.version' "$R/prop.default" 2>/dev/null | head -8
  echo "--- twrp.flags location ---"
  find "$R" -name 'twrp.flags' 2>/dev/null | head -3
  echo "--- twrp theme ---"
  ls "$R/twres" | head -5
} > "$OUT" 2>&1
