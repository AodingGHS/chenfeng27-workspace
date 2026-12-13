#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  for base in \
    "https://github.com" \
    "https://ghfast.top/https://github.com" \
    "https://gh-proxy.com/https://github.com" \
    "https://ghproxy.net/https://github.com" \
    "https://mirror.ghproxy.com/https://github.com" \
    "https://hub.gitmirror.com/https://github.com" \
    "https://gitclone.com/github.com" ; do
    t0=$(date +%s)
    if timeout 25 git ls-remote "${base}/minimal-manifest-twrp/platform_manifest_twrp_aosp" >/dev/null 2>&1; then
      echo "OK   ${base} ($(( $(date +%s) - t0 ))s)"
    else
      echo "FAIL ${base} ($(( $(date +%s) - t0 ))s)"
    fi
  done
} > "$OUT" 2>&1
