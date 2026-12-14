#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fetch-record.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
RUN=49155233248

echo "=== artifacts ==="
"$GH" api "repos/AodingGHS/UniXNU/actions/runs/$RUN/artifacts" \
  --jq '.artifacts[] | "\(.name)  \(.size_in_bytes) bytes"' 2>&1

echo
echo "=== download ==="
DEST="$W/build-logs/ci-macos/artifacts"
rm -rf "$DEST"/*
"$GH" run download "$RUN" -R AodingGHS/UniXNU -D "$DEST" 2>&1 | tail -4

echo
echo "=== locate prelink.log ==="
P=$(find "$DEST" -name 'prelink.log' | head -1)
echo "prelink.log: $P"
if [ -n "$P" ]; then
  sed 's/\x1b\[[0-9;]*m//g' "$P" | grep -E 'prelink record|native_original_branches|^missing|^stubbed|wrote|end of prelink' | head -40
  echo "..."
  echo "total missing+stubbed lines: $(sed 's/\x1b\[[0-9;]*m//g' "$P" | grep -cE '^(missing|stubbed)\t')"
fi
echo
echo "=== also list the failure record (.failed.json) if present ==="
find "$DEST" -name '*.json' | head
echo "FETCH_RECORD_DONE"
