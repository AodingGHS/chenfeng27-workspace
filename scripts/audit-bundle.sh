#!/usr/bin/env bash
# Merge the text source of UniXNU-sm8635-common and UniXNU-chenfeng27 into one audit bundle.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/audit-bundle.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

DIST="$W/dist"
OUT="$DIST/audit-bundle.txt"
SOC="$W/device-repos/UniXNU-sm8635-common"
DEV="$W/device-repos/UniXNU-chenfeng27"

is_binary() {
  # Binary iff the first 8000 bytes contain a NUL: keep only NUL bytes and test for any remainder.
  [ -n "$(head -c 8000 "$1" | LC_ALL=C tr -d -c '\0')" ]
}

{
  echo "======================================================================"
  echo "chenfeng27 iPhone 27.0.1 (24A446) 适配 — 源码审计合并包"
  echo "生成时间: $(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo
  echo "包含仓库（文本源码，按 git ls-files 顺序）:"
  echo "  1) UniXNU-sm8635-common   $(git -C "$SOC" rev-parse HEAD)"
  echo "  2) UniXNU-chenfeng27      $(git -C "$DEV" rev-parse HEAD)"
  echo
  echo "说明: 每个文件前有 '===== 文件: <仓库>/<路径> =====' 分隔。二进制文件已跳过。"
  echo "======================================================================"
  echo

  emit() {
    local repo_name="$1" repo_path="$2"
    echo "######################################################################"
    echo "# 仓库: $repo_name  (HEAD $(git -C "$repo_path" rev-parse --short HEAD))"
    echo "######################################################################"
    echo
    while IFS= read -r file; do
      [ -z "$file" ] && continue
      local full="$repo_path/$file"
      [ -f "$full" ] || continue
      if is_binary "$full"; then
        echo "----- 文件: $repo_name/$file  [二进制，已跳过] -----"
        echo
        continue
      fi
      echo "===== 文件: $repo_name/$file ====="
      cat "$full"
      echo
    done < <(git -C "$repo_path" ls-files | sort)
  }

  emit "UniXNU-sm8635-common" "$SOC"
  emit "UniXNU-chenfeng27" "$DEV"
} > "$OUT"

echo "written: $OUT"
echo "lines: $(wc -l < "$OUT")"
echo "bytes: $(wc -c < "$OUT")"
echo
echo "=== per-repo file inventory ==="
echo "-- UniXNU-sm8635-common ($(git -C "$SOC" ls-files | wc -l) files) --"
git -C "$SOC" ls-files | sort
echo "-- UniXNU-chenfeng27 ($(git -C "$DEV" ls-files | wc -l) files) --"
git -C "$DEV" ls-files | sort
echo "AUDIT_BUNDLE_DONE"
