#!/usr/bin/env bash
set -u
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp" || exit 0
  echo "time: $(date -Is)"
  source build/envsetup.sh >/dev/null 2>&1
  echo "--- lunch 3-part ---"
  lunch twrp_chenfeng-ap2a-eng 2>&1 | tail -8
  echo "P=[$TARGET_PRODUCT] R=[$TARGET_RELEASE] V=[$TARGET_BUILD_VARIANT]"
  echo "--- lunch 2-part ---"
  lunch twrp_chenfeng-eng 2>&1 | tail -6
  echo "P=[$TARGET_PRODUCT] R=[$TARGET_RELEASE] V=[$TARGET_BUILD_VARIANT]"
  echo "--- find product makefile ---"
  ls -l device/xiaomi/sm8650/twrp_chenfeng.mk
  echo "--- lunch() definition ---"
  declare -f lunch | head -40
} > "$OUT" 2>&1
