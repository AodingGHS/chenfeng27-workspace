#!/usr/bin/env bash
# no `set -u`
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp" || exit 0
  echo "time: $(date -Is)"
  mkdir -p out
  : > out/release_config_entrypoint.scl.mk
  echo "--- rbcrun present? ---"
  ls prebuilts/build-tools/*/bin/rbcrun 2>/dev/null || echo "(no rbcrun)"
  echo "--- lunch with empty release-config mk ---"
  source build/envsetup.sh >/dev/null 2>&1
  lunch twrp_chenfeng-ap2a-eng 2>&1 | tail -12
  echo "P=[$TARGET_PRODUCT] R=[$TARGET_RELEASE] V=[$TARGET_BUILD_VARIANT]"
  echo "--- out dir ---"
  ls -l out/release_config_entrypoint.scl* 2>/dev/null
} > "$OUT" 2>&1
