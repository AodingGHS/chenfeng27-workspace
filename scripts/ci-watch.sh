#!/usr/bin/env bash
# Watch the macOS build run until it finishes, then save the log and pull out the first error.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
OUT="$W/build-logs/ci-macos"
LOG="$OUT/watch.log"
mkdir -p "$OUT"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
R="AodingGHS/UniXNU"
RUN_ID="${1:-49057076673}"

echo "watching $R run $RUN_ID  $(date)"
for i in $(seq 1 180); do
  info=$("$GH" run view "$RUN_ID" -R "$R" --json status,conclusion,displayTitle \
         --jq '"\(.status)|\(.conclusion // "-")|\(.displayTitle)"' 2>/dev/null)
  status=${info%%|*}
  rest=${info#*|}
  conclusion=${rest%%|*}
  echo "[$(date +%H:%M:%S)] $status $conclusion"
  if [ "$status" = "completed" ]; then
    echo "run finished: $conclusion"
    echo "=== download log ==="
    # Save per-run; run.log is the historical default fixture the offline checks compare against.
    RUNLOG="$OUT/run-$RUN_ID.log"
    "$GH" run view "$RUN_ID" -R "$R" --log > "$RUNLOG" 2>"$OUT/log.err"
    echo "log bytes: $(wc -c < "$RUNLOG")"
    echo
    echo "=== failed steps ==="
    "$GH" run view "$RUN_ID" -R "$R" --json jobs \
      --jq '.jobs[] | .name as $j | .steps[] | select(.conclusion=="failure") | "\($j): \(.name)"' 2>&1 | head -10
    echo
    echo "=== first error lines ==="
    grep -n -m 20 -E "error:|fatal error:|Error:|FAILED|unixnu: " "$RUNLOG" 2>/dev/null | head -25
    break
  fi
  sleep 60
done
echo "WATCH_DONE $(date)"
