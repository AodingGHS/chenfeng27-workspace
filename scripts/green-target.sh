#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/green-target.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
RUN=49113161355
echo "=== run ==="
"$GH" run view "$RUN" -R AodingGHS/UniXNU --json url,conclusion,createdAt \
  --jq '.url + "  " + .conclusion + "  " + .createdAt' 2>&1
echo
echo "=== steps ==="
"$GH" run view "$RUN" -R AodingGHS/UniXNU --json jobs \
  --jq '.jobs[] | .steps[] | "\(.number) \(.status) \(.conclusion // "-") \(.name)"' 2>&1 | sed -n '1,20p'
echo
echo "=== artifacts ==="
"$GH" api "repos/AodingGHS/UniXNU/actions/runs/$RUN/artifacts" --jq '.artifacts[] | "\(.name)  \(.size_in_bytes)"' 2>&1
echo
echo "=== download and inspect prelink.log ==="
rm -rf "$W/build-logs/ci-macos/artifacts"/*
"$GH" run download "$RUN" -R AodingGHS/UniXNU -D "$W/build-logs/ci-macos/artifacts" 2>&1 | tail -3
P=$(find "$W/build-logs/ci-macos/artifacts" -name 'prelink.log' | head -1)
echo "log: $P"
sed 's/\x1b\[[0-9;]*m//g' "$P" | grep -E 'wrote |kernel:|native_original_branches|prelink record' | head -10
echo
echo "=== fileset reference (archive log) ==="
A=$(find "$W/build-logs/ci-macos/artifacts" -name 'archive-0*fileset*' | head -1)
echo "log: $A"
sed 's/\x1b\[[0-9;]*m//g' "$A" | tail -6
echo "GREEN_TARGET_DONE"
