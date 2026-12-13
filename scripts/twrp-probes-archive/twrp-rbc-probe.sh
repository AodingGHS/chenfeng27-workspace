#!/usr/bin/env bash
# no `set -u`
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp" || exit 0
  echo "time: $(date -Is)"
  echo "--- rbcrun ---"
  ls -l prebuilts/build-tools/linux-x86/bin/rbcrun 2>/dev/null || echo "(missing)"
  ls prebuilts/build-tools/linux-x86/bin/ 2>/dev/null | grep -iE 'rbc|starlark' || echo "(no rbc/starlark binaries)"
  echo "--- run-starlark definition ---"
  grep -rn 'define run-starlark' -A 20 build/make/core/*.mk 2>/dev/null | head -30
  echo "--- prebuilts/build-tools version ---"
  sed -n '1,5p' prebuilts/build-tools/Android.bp 2>/dev/null
} > "$OUT" 2>&1
