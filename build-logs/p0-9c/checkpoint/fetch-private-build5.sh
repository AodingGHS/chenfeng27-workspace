#!/usr/bin/env bash
# Watch the P0-9C stage-5 checkpoint private build, download/verify artifacts,
# keep a local copy, delete the private GitHub artifacts, and never overwrite
# any previous kernel image.
set -euo pipefail
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
RUN="${1:?run id}"
OUT="$W/build-logs/p0-9c/checkpoint/ci-$RUN"
LOG="$W/build-logs/p0-9c/checkpoint/fetch-$RUN.log"
mkdir -p "$OUT"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
R="AodingGHS/UniXNU-private-build"

echo "watching $R run $RUN  $(date -Iseconds)"
for i in $(seq 1 120); do
  info=$("$GH" run view "$RUN" -R "$R" --json status,conclusion \
         --jq '"\(.status)|\(.conclusion // "-")"' 2>/dev/null || echo 'unknown|-')
  status=${info%%|*}; conclusion=${info#*|}
  echo "[$(date +%H:%M:%S)] $status $conclusion"
  if [ "$status" = "completed" ]; then
    echo "run finished: $conclusion"
    break
  fi
  sleep 30
done
[ "${status:-}" = "completed" ] || { echo "watch timeout"; exit 2; }
echo "=== artifacts ==="
"$GH" api "repos/$R/actions/runs/$RUN/artifacts" \
  --jq '.artifacts[] | "\(.id)  \(.name)  \(.size_in_bytes)"' 2>&1
if [ "$conclusion" != "success" ]; then
  echo "build did not succeed; keeping artifacts untouched for inspection"
  exit 1
fi
echo "=== download ==="
rm -rf "$OUT/artifacts"; mkdir -p "$OUT/artifacts"
"$GH" run download "$RUN" -R "$R" -D "$OUT/artifacts" 2>&1 | tail -3
find "$OUT/artifacts" -type f | head -20
KERNEL=$(find "$OUT/artifacts" -name 'kernel.macho' | head -1)
VERIFY=$(find "$OUT/artifacts" -name 'loader-header-verify.log' | head -1)
echo "kernel.macho: $KERNEL"
echo "verify log:   $VERIFY"
DEST="$W/out/firstboot-p09c5-checkpoint/kernel.macho"
mkdir -p "$(dirname "$DEST")"
python3 - "$KERNEL" "$VERIFY" "$DEST" <<'PY'
import hashlib, re, shutil, sys
from pathlib import Path
kernel, log, dest = (Path(x) for x in sys.argv[1:4])
data = kernel.read_bytes()
digest = hashlib.sha256(data).hexdigest()
print('local kernel.macho bytes:', len(data))
print('local kernel.macho sha256:', digest)
text = log.read_text(errors='replace')
m = re.search(r'size:\s+(\d+) bytes', text)
s = re.search(r'sha256:\s*([0-9a-f]{64})', text)
print('CI log size:', m.group(1) if m else '?')
print('CI log sha256:', s.group(1) if s else '?')
ok = m and s and int(m.group(1)) == len(data) and s.group(1) == digest
print('MATCH:', bool(ok))
if not ok:
    sys.exit(1)
shutil.copyfile(kernel, dest)
print('copied to', dest)
PY
echo "=== delete the private artifacts ==="
IDS=$("$GH" api "repos/$R/actions/runs/$RUN/artifacts" --jq '.artifacts[].id')
for id in $IDS; do
  echo "deleting artifact $id"
  "$GH" api -X DELETE "repos/$R/actions/artifacts/$id" 2>&1 | tail -1
done
echo "artifacts after delete:"
"$GH" api "repos/$R/actions/runs/$RUN/artifacts" --jq '.artifacts[] | "\(.id) \(.name)"' 2>&1 || true
echo "FETCH_VERIFY_DONE"
