#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/pull-display-result.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
RUN=49169521078
DEST="$W/build-logs/ci-macos/artifacts"

echo "=== conclusion ==="
"$GH" run view "$RUN" -R AodingGHS/UniXNU --json conclusion,status --jq '.conclusion + "  " + .status' 2>&1
echo
echo "=== steps ==="
"$GH" run view "$RUN" -R AodingGHS/UniXNU --json jobs \
  --jq '.jobs[] | .steps[] | "\(.number) \(.conclusion // .status) \(.name)"' 2>&1 | sed -n '1,18p'
echo
echo "=== download artifacts ==="
rm -rf "$DEST"/*
"$GH" run download "$RUN" -R AodingGHS/UniXNU -D "$DEST" 2>&1 | tail -2
find "$DEST" -type f | sort
echo
echo "=== loader-header-verify.log ==="
V=$(find "$DEST" -name 'loader-header-verify.log' | head -1)
[ -n "$V" ] && cat "$V"
echo
echo "=== prelink record site count (should still be 1537) ==="
P=$(find "$DEST" -name 'prelink.log' | head -1)
if [ -n "$P" ]; then
  sed 's/\x1b\[[0-9;]*m//g' "$P" | awk -F'\t' '/^(missing|stubbed)/{c++} END{print "sites:", c}'
fi
echo "PULL_DISPLAY_RESULT_DONE"
