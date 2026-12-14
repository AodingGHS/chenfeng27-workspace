#!/usr/bin/env bash
# Download the private build's kernel.macho, verify it against the run's loader-header-verify.log,
# then delete the private artifacts immediately.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
OUT="$W/build-logs/ci-private"
LOG="$OUT/fetch.log"
mkdir -p "$OUT" "$W/out/firstboot"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
R="AodingGHS/UniXNU-private-build"
RUN_ID="${1:?run id}"

echo "=== run status ==="
"$GH" run view "$RUN_ID" -R "$R" --json status,conclusion --jq '.status + "  " + .conclusion' 2>&1

echo
echo "=== artifacts before download ==="
"$GH" api "repos/$R/actions/runs/$RUN_ID/artifacts" \
  --jq '.artifacts[] | "\(.id)  \(.name)  \(.size_in_bytes)"' 2>&1

echo
echo "=== download ==="
rm -rf "$OUT/artifacts"; mkdir -p "$OUT/artifacts"
"$GH" run download "$RUN_ID" -R "$R" -D "$OUT/artifacts" 2>&1 | tail -3
find "$OUT/artifacts" -type f | head -20

KERNEL=$(find "$OUT/artifacts" -name 'kernel.macho' | head -1)
VERIFY=$(find "$OUT/artifacts" -name 'loader-header-verify.log' | head -1)
echo "kernel.macho: $KERNEL"
echo "verify log:   $VERIFY"

echo
echo "=== verify against the run's own log ==="
python3 - "$KERNEL" "$VERIFY" "$W/out/firstboot/kernel.macho" <<'PY'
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

echo
echo "=== git ignore check (out/ must be ignored) ==="
cd "$W"
git check-ignore -v out/firstboot/kernel.macho 2>&1 | head -2 || echo "NOT IGNORED (bad)"

echo
echo "=== delete the private artifacts ==="
IDS=$("$GH" api "repos/$R/actions/runs/$RUN_ID/artifacts" --jq '.artifacts[].id')
for id in $IDS; do
  echo "deleting artifact $id"
  "$GH" api -X DELETE "repos/$R/actions/artifacts/$id" 2>&1 | tail -1
done
echo "artifacts after delete:"
"$GH" api "repos/$R/actions/runs/$RUN_ID/artifacts" --jq '.artifacts[] | "\(.id) \(.name)"' 2>&1 || true
echo "FETCH_VERIFY_DONE"
