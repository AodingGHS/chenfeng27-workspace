#!/usr/bin/env bash
# Dispatch an independent diagnostic kernel build on the existing private mirror.
# The checkpoint patch is injected into the checked-out device repository by the
# workflow's pre_build step; no repository or binary is pushed by this script.
set -euo pipefail
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
OUT="$W/build-logs/p0-9c/checkpoint"
LOG="$OUT/private-dispatch.log"
PATCH="$OUT/p09c-early-checkpoint.patch"
R="AodingGHS/UniXNU-private-build"
GH="$HOME/.local/bin/gh"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
exec >"$LOG" 2>&1

echo "=== dispatch $(date -Iseconds) ==="
[ -f "$PATCH" ] || { echo "missing patch: $PATCH"; exit 1; }
echo "patch sha256: $(sha256sum "$PATCH" | cut -d' ' -f1)"
echo "patch bytes:  $(wc -c < "$PATCH")"
B64=$(base64 -w0 "$PATCH")
PRE_BUILD="python3 -c \"import base64,os,pathlib;d=pathlib.Path(os.environ['DEVICE_DIR']);(d/'patches/xnu/zzzz-p09c-early-checkpoint.patch').write_bytes(base64.b64decode('$B64'));s=d/'patches/xnu/series';t=s.read_text();s.write_text(t.rstrip(chr(10))+chr(10)+'zzzz-p09c-early-checkpoint.patch'+chr(10))\""
echo "pre_build length: ${#PRE_BUILD}"

echo "=== workflow dispatch ==="
"$GH" workflow run "macOS build" -R "$R" \
  -f device_repository=AodingGHS/UniXNU-chenfeng27 \
  -f device_ref=main \
  -f defconfig=chenfeng27_defconfig \
  -f steps=kernel \
  -f xcode=26.6 \
  -f pre_build="$PRE_BUILD" 2>&1 | tail -3
echo "dispatch exit: ${PIPESTATUS[0]}"
sleep 10
echo "=== recent runs ==="
"$GH" run list -R "$R" --limit 3 --json databaseId,status,conclusion,displayTitle,headSha,createdAt \
  --jq '.[] | "\(.databaseId)  \(.status)  \(.conclusion // "-")  \(.displayTitle)  \(.headSha)"'
echo "=== end ==="
