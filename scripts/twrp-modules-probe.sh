#!/usr/bin/env bash
R=/tmp/twrp-check/root
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  echo "--- modules actually in ramdisk ---"
  ls "$R/vendor/lib/modules/" 2>/dev/null
  echo "--- insmod lines in init.recovery.qcom.rc ---"
  grep -n 'insmod' "$R/init.recovery.qcom.rc" 2>/dev/null
  echo "--- twrp.flags (display/touch related) ---"
  grep -nE 'brightness|panel|touch|input|sdcard|usb' "$R/system/etc/twrp.flags" 2>/dev/null | head -20
} > "$OUT" 2>&1
