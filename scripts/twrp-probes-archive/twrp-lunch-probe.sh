#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp" || exit 0
  echo "time: $(date -Is)"
  echo "--- release configs ---"
  ls build/release/ 2>/dev/null | head
  sed -n '1,40p' build/release/release_config_map.mk 2>/dev/null | grep -v '^#' | grep -v '^$' | head -15
  echo "--- COMMON_LUNCH_CHOICES in device tree ---"
  grep -A10 'COMMON_LUNCH_CHOICES' device/xiaomi/sm8650/AndroidProducts.mk
  echo "--- TARGET_RELEASE defaults in twrp vendor config ---"
  grep -rn 'TARGET_RELEASE\|RELEASE_CONFIG' vendor/twrp/config/*.mk 2>/dev/null | head -5
  echo "--- lunch menu ---"
  source build/envsetup.sh >/dev/null 2>&1
  print_lunch_menu 2>&1 | head -20
} > "$OUT" 2>&1
