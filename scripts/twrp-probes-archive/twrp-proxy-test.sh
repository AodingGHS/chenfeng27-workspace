#!/usr/bin/env bash
# Check how many github-hosted projects remain and which github proxy works.
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  cd "$HOME/twrp/.repo/manifests" 2>/dev/null || exit 0
  for r in TeamWin LineageOS github; do
    echo "$r projects: $(grep -ho "remote=\"$r\"" *.xml 2>/dev/null | wc -l)"
  done
  echo "--- proxy tests (git ls-remote, 20s each) ---"
  for base in \
    "https://github.com" \
    "https://gitclone.com/github.com" \
    "https://ghproxy.net/https://github.com" \
    "https://kkgithub.com" \
    "https://github.moeyy.xyz/https://github.com" ; do
    if timeout 20 git ls-remote "${base}/TeamWin/android_system_extras" >/dev/null 2>&1; then
      echo "OK    $base"
    else
      echo "FAIL  $base"
    fi
  done
} > "$OUT" 2>&1
