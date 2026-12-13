#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  cd "$HOME/twrp/prebuilts/build-tools" 2>/dev/null || { echo "no build-tools"; exit 0; }
  echo "commits: $(git rev-list --count HEAD 2>/dev/null)"
  echo "--- rbcrun in history (path search) ---"
  git log --all --oneline --name-only -- '*rbcrun*' 2>/dev/null | head -10
  echo "--- ls-tree of origin/android14-qpr3 (if fetched) ---"
  for ref in origin/android14-qpr3-release origin/android14-qpr1-release origin/main; do
    echo "[$ref] $(git ls-tree -r --name-only "$ref" 2>/dev/null | grep -c rbcrun)"
  done
  echo "--- any rbcrun in objects ---"
  git rev-list --all --objects 2>/dev/null | grep -i rbcrun | head -3
} > "$OUT" 2>&1
