#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/verify-green.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
RUN=49157435872
DEST="$W/build-logs/ci-macos/artifacts"

echo "=== download artifact ==="
rm -rf "$DEST"/*
"$GH" run download "$RUN" -R AodingGHS/UniXNU -D "$DEST" 2>&1 | tail -3
P=$(find "$DEST" -name 'prelink.log' | head -1)
echo "prelink.log: $P"
if [ -n "$P" ]; then
  sed 's/\x1b\[[0-9;]*m//g' "$P" | grep -E 'wrote .*kernel\.macho|prelink record|native_original_branches|end of prelink' | head -6
  echo "missing+stubbed sites: $(sed 's/\x1b\[[0-9;]*m//g' "$P" | awk -F'\t' '/^(missing|stubbed)/{c++} END{print c}')"
fi

echo
echo "=== check_ci_identity.py on the new run log ==="
# The watcher saved the workflow stdout log to build-logs/ci-macos/run.log (the new run).
RUNLOG="$W/build-logs/ci-macos/run.log"
if [ -f "$RUNLOG" ]; then
  cd "$W"
  python3 -B ios27/check_ci_identity.py "$RUNLOG" 2>&1 | tail -25
  echo "exit=${PIPESTATUS[0]}"
else
  echo "run.log missing at $RUNLOG"
fi
echo "VERIFY_GREEN_DONE"
