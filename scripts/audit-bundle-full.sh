#!/usr/bin/env bash
# Build ONE comprehensive audit-bundle.txt: device repos (text source), probe vs chenfeng27 diff,
# UniXNU fork diff vs upstream, and the curated workspace (tree + docs + scripts + error logs).
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/audit-bundle-full.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0

OUT="$W/dist/audit-bundle.txt"
SOC="$W/device-repos/UniXNU-sm8635-common"
DEV="$W/device-repos/UniXNU-chenfeng27"
PROBE="$W/device-repos/UniXNU-chenfeng27-probe"
FORK="$HOME/UniXNU-fork"
FORK_BASE="46e733132a52b16fb92f12802cfbe244814e6f2b"

is_binary() { [ -n "$(head -c 8000 "$1" 2>/dev/null | LC_ALL=C tr -d -c '\0')" ]; }
sep()  { printf '\n\n%s\n\n' "$1"; }

emit_file() {  # emit_file <label> <path> [maxbytes]
  local label="$1" path="$2" max="${3:-0}"
  if [ ! -f "$path" ]; then
    echo "===== [缺失] $label ====="; echo; return
  fi
  if is_binary "$path"; then
    echo "===== [二进制，跳过] $label ====="; echo; return
  fi
  echo "===== 文件: $label ====="
  if [ "$max" -gt 0 ]; then head -c "$max" "$path"; else cat "$path"; fi
  echo
}

{
  echo "======================================================================"
  echo "chenfeng27 iPhone 27.0.1 (24A446) 适配 — 完整源码审计合并包"
  echo "生成: $(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo
  echo "A. 设备仓库文本源码"
  echo "   UniXNU-sm8635-common   $(git -C "$SOC" rev-parse HEAD)"
  echo "   UniXNU-chenfeng27      $(git -C "$DEV" rev-parse HEAD)"
  echo "B. UniXNU-chenfeng27-probe 与 chenfeng27 的 diff（SM8550 对照组）probe@$(git -C "$PROBE" rev-parse --short HEAD)"
  echo "C. UniXNU fork 相对上游的 git diff（fork@$(git -C "$FORK" rev-parse --short HEAD)，基线 $(echo "$FORK_BASE" | cut -c1-7)）"
  echo "D. 工作区：目录树 + 关键设计文档 + 构建/刷机脚本 + 报错日志"
  echo "======================================================================"

  # ---------------- A. device repos ----------------
  sep "########################## A. 设备仓库文本源码 ##########################"
  for pair in "UniXNU-sm8635-common|$SOC" "UniXNU-chenfeng27|$DEV"; do
    name="${pair%%|*}"; path="${pair##*|}"
    echo "===== 仓库: $name (HEAD $(git -C "$path" rev-parse --short HEAD)) ====="
    while IFS= read -r f; do
      [ -n "$f" ] && emit_file "$name/$f" "$path/$f"
    done < <(git -C "$path" ls-files | sort)
  done

  # ---------------- B. probe vs chenfeng27 diff ----------------
  sep "########################## B. probe ↔ chenfeng27 diff（SM8550 对照组） ##########################"
  echo "生成方式: diff -ruN（无共享 git 历史，逐文件文本差异）。"
  diff -ruN --exclude=.git "$PROBE" "$DEV" 2>/dev/null | head -c 2000000

  # ---------------- C. fork vs upstream diff ----------------
  sep "########################## C. UniXNU fork 相对上游的 git diff ##########################"
  git -C "$FORK" diff --stat "$FORK_BASE"..HEAD
  echo
  git -C "$FORK" diff "$FORK_BASE"..HEAD -- .github/workflows/macos.yml scripts/unixnu/boot_template.py scripts/unixnu/test_boot_template.py
  echo
  echo "--- 新增: iPhone OS profile（fork 内相对上游为全新文件）---"
  for f in $(git -C "$FORK" diff --name-only --diff-filter=A "$FORK_BASE"..HEAD); do
    emit_file "fork/$f" "$FORK/$f"
  done
  echo
  echo "--- 说明: kits/XnuPrelink 是 git submodule，其内容在独立仓库，此处未展开 ---"

  # ---------------- D. workspace curated ----------------
  sep "########################## D. 工作区（tree + 文档 + 脚本 + 日志） ##########################"
  echo "===== D.1 目录树 ====="
  (cd "$W" && find . -not -path './.git/*' -not -path './out/*' -not -path './.git' | LC_ALL=C sort | head -c 400000)

  echo
  echo "===== D.2 关键设计文档（根目录 *.md）====="
  for m in "$W"/*.md; do
    emit_file "docs/$(basename "$m")" "$m"
  done

  echo
  echo "===== D.3 构建/刷机脚本 ====="
  for s in "$W"/scripts/*.sh "$W"/scripts/*.ps1 "$W"/scripts/*.cmd "$W"/Start-DeepSeek.py; do
    [ -f "$s" ] && emit_file "scripts/$(basename "$s")" "$s"
  done
  for s in "$W"/ios27/*.sh "$W"/ios27/*.py; do
    [ -f "$s" ] && emit_file "ios27/$(basename "$s")" "$s"
  done

  echo
  echo "===== D.4 报错/构建日志（文本，单文件截断 1.5MB）====="
  for l in \
    build-logs/ci-macos/run.log \
    build-logs/ci-macos/artifacts/unixnu-chenfeng27-logs-1/prelink.log \
    build-logs/ci-macos/artifacts/unixnu-chenfeng27-logs-1/kernel-bootstrap.log \
    build-logs/green-target.log \
    build-logs/iphone-local-build.log \
    build-logs/sm8635/mr1/build.log build-logs/sm8635/mr2/build.log build-logs/sm8635/mr3/build.log \
    build-logs/sm8635/mr3/README.md build-logs/sm8635/mr2/README.md build-logs/sm8635/mr1/README.md \
    build-logs/twrp12-build.log \
    build-logs/ci-macos/artifacts/unixnu-chenfeng27-logs-1/archive-07-fileset-reference-logged.log; do
    [ -f "$W/$l" ] && emit_file "$l" "$W/$l" 1572864
  done
} > "$OUT"

echo "written: $OUT"
echo "lines: $(wc -l < "$OUT")  bytes: $(wc -c < "$OUT")"
echo "AUDIT_BUNDLE_FULL_DONE"
