#!/usr/bin/env bash
# Apply the patch series locally and stop at the first real failure; the goal of this run is to
# prove the series now applies, not to produce a kernel.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/local-patch-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
cd "$HOME/UniXNU" || exit 1
echo "=== build kernel (honest repo, local; expected to stop at __ptrauth) ==="
timeout 1200 ./unixnu build kernel -D "$W/device-repos/UniXNU-chenfeng27" -j 8 2>&1 | tail -40
echo "exit=$?"
echo
echo "=== did any patch fail? ==="
grep -E 'patch does not apply|patch failed|git failed' "$LOG" 2>/dev/null | head -5 || true
echo
echo "=== last applied patch ==="
grep -E '^== kernel: patch ' "$W/../build-logs/local-patch-check.log" 2>/dev/null | tail -3
echo "LOCAL_PATCH_CHECK_DONE"
