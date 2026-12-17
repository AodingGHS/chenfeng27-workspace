#!/usr/bin/env bash
# Retry private run 49580542952 when GitHub hosted macOS runner capacity cancels
# it before any build step. On success, fetch-private-build8-flux.sh downloads via
# FluxDown, verifies, deletes private artifacts, and copies the kernel to
# out/firstboot-p09c9-iolock/kernel.macho. No device access.
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
OUT="$W/build-logs/p0-9c/checkpoint"
RUN=49580542952
R=AodingGHS/UniXNU-private-build
GH="$HOME/.local/bin/gh"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
exec >"$OUT/retry-build8.log" 2>&1
echo "=== retry wrapper start $(date -Iseconds) ==="
for attempt in 5 6 7 8 9 10 11 12 13 14 15 16; do
  info=$("$GH" run view "$RUN" -R "$R" --json status,conclusion,attempt \
        --jq '"\(.status)|\(.conclusion // "-")|\(.attempt)"' 2>/dev/null || echo 'unknown|-|-')
  status=${info%%|*}; rest=${info#*|}; conclusion=${rest%%|*}; cur_attempt=${rest#*|}
  echo "[$(date +%H:%M:%S)] before retry: $status $conclusion attempt=$cur_attempt"
  if [ "$status" = "completed" ] && [ "$conclusion" = "success" ]; then
    echo "run already succeeded; fetching"
    if bash "$OUT/fetch-private-build8-flux.sh" "$RUN"; then
      echo "RETRY_WRAPPER_SUCCESS $(date -Iseconds)"
      exit 0
    fi
    echo "fetch after success failed; preserving log and stopping"
    exit 1
  fi
  echo "[$(date +%H:%M:%S)] rerun attempt $attempt"
  if ! "$GH" run rerun "$RUN" -R "$R" >/dev/null 2>&1; then
    echo "rerun command failed; sleeping 300s"
    sleep 300
    continue
  fi
  sleep 8
  "$GH" run view "$RUN" -R "$R" --json status,conclusion,attempt --jq '{status,conclusion,attempt}' 2>/dev/null || true
  if bash "$OUT/fetch-private-build8-flux.sh" "$RUN"; then
    echo "RETRY_WRAPPER_SUCCESS $(date -Iseconds) attempt=$attempt"
    exit 0
  fi
  # Preserve this attempt's log before the next fetch overwrites it.
  got=$("$GH" run view "$RUN" -R "$R" --json attempt --jq '.attempt' 2>/dev/null || echo "$attempt")
  cp -f "$OUT/fetch-$RUN.log" "$OUT/fetch-$RUN-attempt${got}-capacity.log" 2>/dev/null || true
  echo "[$(date +%H:%M:%S)] attempt $got did not succeed; sleeping 1800s before next retry"
  sleep 1800
done
echo "RETRY_WRAPPER_EXHAUSTED $(date -Iseconds)"
exit 1
