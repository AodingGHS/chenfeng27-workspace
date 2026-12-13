#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  echo "--- TeamWin projects fetched ---"
  ls -1 "$HOME/twrp/.repo/projects/TeamWin" 2>/dev/null
  echo "--- LineageOS ---"
  ls -1 "$HOME/twrp/.repo/projects/LineageOS" 2>/dev/null
  echo "--- current fetch repo size ---"
  du -sh "$HOME/twrp/.repo/project-objects/TeamWin" 2>/dev/null
  ls -l "$HOME/twrp/.repo/project-objects/TeamWin" 2>/dev/null | sed -n '1,10p'
  echo "--- net check (5s) ---"
  timeout 8 curl -o /dev/null -s -w 'tsinghua %{speed_download} B/s\n' \
    https://mirrors.tuna.tsinghua.edu.cn/git/AOSP/platform/system/core/info/refs?service=git-upload-pack || echo "tsinghua fail"
} > "$OUT" 2>&1
