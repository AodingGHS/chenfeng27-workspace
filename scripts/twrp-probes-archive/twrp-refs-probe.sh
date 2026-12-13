#!/usr/bin/env bash
set -u
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  echo "--- remote refs (heads+tags sample) ---"
  timeout 60 git ls-remote https://mirrors.tuna.tsinghua.edu.cn/git/AOSP/platform/build/release 2>&1 | \
    awk '{print $2}' | sed 's#refs/##' | grep -E 'heads|tags' | head -25
  echo "--- count ---"
  timeout 60 git ls-remote https://mirrors.tuna.tsinghua.edu.cn/git/AOSP/platform/build/release 2>/dev/null | wc -l
} > "$OUT" 2>&1
