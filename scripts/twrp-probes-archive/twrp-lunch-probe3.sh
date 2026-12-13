#!/usr/bin/env bash
# no `set -u`: envsetup.sh references $TOP before defining it
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp" || exit 0
  echo "time: $(date -Is)"
  source build/envsetup.sh >/dev/null 2>&1
  echo "--- lunch 3-part ---"
  lunch twrp_chenfeng-ap2a-eng 2>&1 | tail -10
  echo "P=[$TARGET_PRODUCT] R=[$TARGET_RELEASE] V=[$TARGET_BUILD_VARIANT]"
  echo "--- lunch function source ---"
  declare -f lunch | sed -n '1,45p'
} > "$OUT" 2>&1
