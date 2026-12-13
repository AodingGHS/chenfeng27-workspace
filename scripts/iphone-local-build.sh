#!/usr/bin/env bash
# Local target-profile kernel build attempt: prove sources fetch, all patches apply and the config
# is right for the iPhone target. It is expected to stop at the known four-argument __ptrauth
# limitation of the Linux toolchain; that stop point is the evidence.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/iphone-local-build.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
cd "$HOME/UniXNU-fork" || exit 1
echo "fork HEAD: $(git rev-parse --short HEAD)"
echo "=== build kernel (iPhone target, local Linux toolchain) $(date) ==="
timeout 1500 ./unixnu build kernel -D "$W/device-repos/UniXNU-chenfeng27" \
  --os ios-27.0.1-24A446 -j 8 2>&1 | tail -50
echo "exit=$?"
echo
OUT="$HOME/UniXNU-fork/out/chenfeng27/ios-27.0.1-24A446/chenfeng27"
echo "=== applied patches ==="
ls "$OUT/xnu-patches.list" 2>/dev/null && wc -l < "$OUT/xnu-patches.list"
echo "=== first error in the bootstrap log ==="
grep -n -m 4 -E 'error:|patch does not apply|__ptrauth' "$OUT/logs/kernel-bootstrap.log" 2>/dev/null | head -8
echo "IPHONE_LOCAL_BUILD_DONE $(date)"
