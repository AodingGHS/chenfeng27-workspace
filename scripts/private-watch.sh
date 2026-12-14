#!/usr/bin/env bash
# Watch the PRIVATE mirror run, then download and verify the built kernel.macho.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
OUT="$W/build-logs/ci-private"
LOG="$OUT/watch.log"
mkdir -p "$OUT"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
R="AodingGHS/UniXNU-private-build"
RUN_ID="${1:?run id}"

echo "watching $R run $RUN_ID  $(date)"
for i in $(seq 1 180); do
  info=$("$GH" run view "$RUN_ID" -R "$R" --json status,conclusion \
         --jq '"\(.status)|\(.conclusion // "-")"' 2>/dev/null)
  status=${info%%|*}; conclusion=${info#*|}
  echo "[$(date +%H:%M:%S)] $status $conclusion"
  if [ "$status" = "completed" ]; then
    echo "run finished: $conclusion"
    echo "=== artifacts ==="
    "$GH" api "repos/$R/actions/runs/$RUN_ID/artifacts" \
      --jq '.artifacts[] | "\(.id)  \(.name)  \(.size_in_bytes)"'
    break
  fi
  sleep 60
done
echo "PRIVATE_WATCH_DONE $(date)"
