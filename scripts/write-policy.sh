#!/usr/bin/env bash
# Regenerate the iPhone prelink policy from the real record, review, commit, push, re-dispatch.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/write-policy.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
DEV="$W/device-repos/UniXNU-chenfeng27"
P=$(find "$W/build-logs/ci-macos/artifacts" -name 'prelink.log' | head -1)

echo "=== regenerate (--write) ==="
cd "$W"
python3 -B ios27/derive_prelink_policy.py "$P" --write 2>&1 | tail -8
echo "exit=${PIPESTATUS[0]}"

echo
echo "=== resulting policy summary ==="
python3 - "$DEV/package/prelink-regression.json" <<'PY'
import json, sys
policy = json.load(open(sys.argv[1]))
miss = sum(len(v) for v in policy['missing'].values())
stub = sum(len(v) for v in policy['stubbed'].values())
print('kernelcache_sha256:', policy['kernelcache_sha256'][:16] + '...')
print('missing sites:', miss, ' owners:', len(policy['missing']))
print('stubbed sites:', stub, ' owners:', len(policy['stubbed']))
print('required_original_branches:', len(policy['required_original_branches']))
print('description:', policy['description'][:80])
PY

echo
echo "=== commit + push ==="
cd "$DEV"
git add package/prelink-regression.json
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27: regenerate the prelink policy from the iPhone 24A446 kernel's own record (1537 sites, fa07057b)"
git push origin main 2>&1 | tail -1
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"

echo
echo "=== re-dispatch to green ==="
"$GH" workflow run "macOS build" -R AodingGHS/UniXNU \
  -f device_repository=AodingGHS/UniXNU-chenfeng27 \
  -f device_ref=main \
  -f defconfig=chenfeng27_defconfig \
  -f steps=kernel \
  -f xcode=26.6 2>&1 | tail -1
sleep 12
"$GH" run list -R AodingGHS/UniXNU --limit 2 --json databaseId,status,displayTitle \
  --jq '.[] | "\(.databaseId)  \(.status)  \(.displayTitle)"'
echo "WRITE_POLICY_DONE"
