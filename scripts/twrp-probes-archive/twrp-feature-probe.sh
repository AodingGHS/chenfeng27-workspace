#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  echo "--- BOARD_EXCLUDE_KERNEL_FROM_RECOVERY_IMAGE support ---"
  grep -rn "EXCLUDE_KERNEL_FROM_RECOVERY" "$HOME/twrp/build/make/core/Makefile" 2>/dev/null | head -5
  echo "--- BOARD_RAMDISK_USE_LZ4 support ---"
  grep -rn "RAMDISK_USE_LZ4" "$HOME/twrp/build/make/core" 2>/dev/null | head -3
  echo "--- twrp version file ---"
  sed -n '1,5p' "$HOME/twrp/vendor/twrp/config/version.mk" 2>/dev/null
  echo "--- device tree present? ---"
  ls "$HOME/twrp/device/xiaomi/sm8650" 2>/dev/null | head -4
} > "$OUT" 2>&1
