#!/usr/bin/env bash
# Watch the P0-9C stage-16 get_lockdown_mode_state reviewed pin private build, download artifacts through FluxDown
# (local aria2-compatible RPC), verify, delete the GitHub artifacts, and never
# overwrite any previous kernel image.
set -euo pipefail
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
RUN="${1:?run id}"
OUT="$W/build-logs/p0-9c/checkpoint/ci-$RUN"
LOG="$W/build-logs/p0-9c/checkpoint/fetch-$RUN.log"
mkdir -p "$OUT/artifacts"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
R="AodingGHS/UniXNU-private-build"
WINPY="/mnt/c/Users/25092/AppData/Local/Programs/Python/Python312/python.exe"
FLUX_PY="$W/build-logs/p0-9c/checkpoint/fluxdown_fetch.py"
REQ_DIR="/mnt/c/Users/25092/AppData/Local/Temp/opencode"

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
  --jq '.artifacts[] | "\(.id)\t\(.name)\t\(.size_in_bytes)"' 2>&1 | tee "$OUT/artifacts.tsv"
if [ "$conclusion" != "success" ]; then
  echo "build did not succeed; keeping artifacts untouched for inspection"
  exit 1
fi
GH_TOKEN=$("$GH" auth token)
wslpath -w "$OUT/artifacts" >/dev/null || true

mapfile -t artifact_lines < "$OUT/artifacts.tsv"
for line in "${artifact_lines[@]}"; do
  [ -n "$line" ] || continue
  IFS=$'\t' read -r id name size <<< "$line"
  echo "=== artifact $name id=$id size=$size ==="
  headers="$OUT/headers-$id.txt"
  curl -sS --max-time 60 -D "$headers" -o /dev/null \
    -H "Authorization: Bearer $GH_TOKEN" -H "Accept: application/vnd.github+json" \
    "https://api.github.com/repos/$R/actions/artifacts/$id/zip" </dev/null
  loc=$(grep -i '^location:' "$headers" | tail -1 | sed 's/^[Ll]ocation:[[:space:]]*//' | tr -d '\r\n')
  if [ -z "$loc" ]; then
    echo "no redirect Location for artifact $id"; head -20 "$headers"; exit 1
  fi
  echo "signed URL acquired (length ${#loc})"
  win_artifacts=$(wslpath -w "$OUT/artifacts")
  req="$REQ_DIR/flux_req_$RUN.json"
  python3 - "$loc" "$win_artifacts" "$name.zip" "$req" <<'PY'
import json, sys
from pathlib import Path
Path(sys.argv[4]).write_text(json.dumps({
    'url': sys.argv[1], 'dir': sys.argv[2], 'out': sys.argv[3], 'timeout': 1800
}), encoding='utf-8')
PY
  req_win=$(wslpath -w "$req")
  flux_py_win=$(wslpath -w "$FLUX_PY")
  "$WINPY" "$flux_py_win" "$req_win" </dev/null 2>&1 || { echo "FluxDown download failed for $name"; exit 1; }
  zip="$OUT/artifacts/$name.zip"
  if [ ! -s "$zip" ]; then echo "missing zip $zip"; exit 1; fi
  mkdir -p "$OUT/artifacts/$name"
  python3 - "$zip" "$OUT/artifacts/$name" <<'PY'
import sys, zipfile
from pathlib import Path
z, dest = Path(sys.argv[1]), Path(sys.argv[2])
with zipfile.ZipFile(z) as f:
    names = f.namelist()
    print('zip entries:', len(names), names[:5])
    for member in f.infolist():
        target = (dest / member.filename).resolve()
        if not str(target).startswith(str(dest.resolve())):
            raise SystemExit('unsafe zip member ' + member.filename)
    f.extractall(dest)
PY
  rm -f "$zip" "$headers"
done

KERNEL=$(find "$OUT/artifacts" -name 'kernel.macho' | head -1)
VERIFY=$(find "$OUT/artifacts" -name 'loader-header-verify.log' | head -1)
echo "kernel.macho: $KERNEL"
echo "verify log:   $VERIFY"
DEST="$W/out/firstboot-p09c16-lockdown/kernel.macho"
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
