#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/run-515-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"

echo "=== run 49151511685 jobs ==="
"$GH" api "repos/AodingGHS/UniXNU/actions/runs/49151511685/jobs" \
  --jq '.jobs[] | "\(.name)  \(.conclusion // .status)  \(.started_at)  \(.completed_at)"' 2>&1
echo
echo "=== steps of the failed job ==="
JOB_ID=$("$GH" api "repos/AodingGHS/UniXNU/actions/runs/49151511685/jobs" --jq '.jobs[0].id' 2>/dev/null)
echo "job id: $JOB_ID"
"$GH" api "repos/AodingGHS/UniXNU/actions/jobs/$JOB_ID" \
  --jq '.steps[] | "\(.number) \(.name)  ->  \(.conclusion // .status)"' 2>&1
echo "RUN_515_CHECK_DONE"
