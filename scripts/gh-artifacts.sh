#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
OUT="$W/build-logs/ci-macos/artifacts"
LOG="$W/build-logs/gh-artifacts.log"
mkdir -p "$(dirname "$LOG")" "$OUT"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
R="AodingGHS/UniXNU"
RUN="${1:-49061115364}"
echo "=== artifacts of $RUN ==="
"$GH" run view "$RUN" -R "$R" --json jobs --jq '.jobs[].name' 2>&1
"$GH" api "repos/$R/actions/runs/$RUN/artifacts" \
  --jq '.artifacts[] | "\(.name)  \(.size_in_bytes) bytes  expired=\(.expired)"' 2>&1
echo
echo "=== download ==="
rm -rf "$OUT"/*
"$GH" run download "$RUN" -R "$R" -D "$OUT" 2>&1 | tail -5
echo "rc=$?"
echo
find "$OUT" -type f | head -20
echo
echo "=== archive-07 log (fileset reference) ==="
f=$(find "$OUT" -name '*archive-07*' | head -1)
echo "file: $f"
[ -n "$f" ] && tail -60 "$f"
echo "GH_ARTIFACTS_DONE"
