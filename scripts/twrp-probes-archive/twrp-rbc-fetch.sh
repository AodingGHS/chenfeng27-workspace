#!/usr/bin/env bash
# no `set -u`
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp" || exit 0
  echo "time: $(date -Is)"
  echo "--- build-tools bin ---"
  ls prebuilts/build-tools/linux-x86/bin/ 2>/dev/null | head -20
  echo "--- build-tools git rev ---"
  git -C prebuilts/build-tools log -1 --format='%H %s' 2>/dev/null
  echo "--- try sparse fetch of rbcrun from Tsinghua qpr3 ---"
  rm -rf /tmp/bt && mkdir -p /tmp/bt && cd /tmp/bt
  git init -q .
  git remote add origin https://mirrors.tuna.tsinghua.edu.cn/git/AOSP/platform/prebuilts/build-tools
  timeout 180 git fetch --depth 1 --filter=blob:none origin android14-qpr3-release 2>&1 | tail -3
  git checkout FETCH_HEAD -- linux-x86/bin/rbcrun 2>&1 | tail -3
  ls -l linux-x86/bin/rbcrun 2>/dev/null || echo "(no rbcrun in that branch)"
} > "$OUT" 2>&1
