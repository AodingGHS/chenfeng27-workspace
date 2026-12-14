#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/pull-verify-result.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
RUN=49167114658
DEST="$W/build-logs/ci-macos/artifacts"

echo "=== conclusion ==="
"$GH" run view "$RUN" -R AodingGHS/UniXNU --json conclusion,status,url --jq '.conclusion + "  " + .status + "  " + .url' 2>&1

echo
echo "=== artifacts ==="
"$GH" api "repos/AodingGHS/UniXNU/actions/runs/$RUN/artifacts" --jq '.artifacts[] | "\(.name)  \(.size_in_bytes) bytes"' 2>&1

echo
echo "=== download + inspect loader-header-verify.log ==="
rm -rf "$DEST"/*
"$GH" run download "$RUN" -R AodingGHS/UniXNU -D "$DEST" 2>&1 | tail -2
V=$(find "$DEST" -name 'loader-header-verify.log' | head -1)
echo "verify log: $V"
if [ -n "$V" ]; then
  echo "---- full content ----"
  cat "$V"
fi
echo
echo "=== confirm no binary in the artifact ==="
find "$DEST" -type f | grep -vE '\.log$' || echo "  (only .log files present)"
echo "PULL_VERIFY_RESULT_DONE"
