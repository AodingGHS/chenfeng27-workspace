#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/extract-layout.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
RUN=49160421300
DEST="$W/build-logs/ci-macos/artifacts"

echo "=== run conclusion ==="
"$GH" run view "$RUN" -R AodingGHS/UniXNU --json status,conclusion --jq '.status + "  " + (.conclusion // "-")' 2>&1

echo
echo "=== download artifact ==="
rm -rf "$DEST"/*
"$GH" run download "$RUN" -R AodingGHS/UniXNU -D "$DEST" 2>&1 | tail -3
P=$(find "$DEST" -name 'prelink.log' | head -1)
echo "prelink.log: $P"

echo
echo "=== extract the macho layout JSON ==="
if [ -n "$P" ]; then
  sed 's/\x1b\[[0-9;]*m//g' "$P" | awk '/===== macho layout: /{f=1} f{print} /===== end of macho layout =====/{f=0}' > "$W/build-logs/sm8635/ios-27.0.1-24A446/kernel-macho-layout.txt"
  echo "layout saved ($(wc -l < "$W/build-logs/sm8635/ios-27.0.1-24A446/kernel-macho-layout.txt") lines)"
  cat "$W/build-logs/sm8635/ios-27.0.1-24A446/kernel-macho-layout.txt"
fi
echo "EXTRACT_LAYOUT_DONE"
