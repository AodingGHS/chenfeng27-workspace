#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-stack-shift-series.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
cd "$W/device-repos/UniXNU-chenfeng27-probe" || exit 1
cat > patches/xnu/series <<'SERIES'
# Device-specific XNU patches, applied after the arch, SoC and OS series.
#
# chenfeng-kernel-stack-shift.patch publishes unixnu_kernel_stack_shift, which XnuPrelink's
# reviewed site for the 24A446 profile requires. Without it the prelink step rejects the build
# and --allow-missing does not cover reviewed sites.
chenfeng-kernel-stack-shift.patch
SERIES
cat patches/xnu/series
git add patches/xnu/series patches/xnu/chenfeng-kernel-stack-shift.patch
git commit -q -m "probe: publish unixnu_kernel_stack_shift for the 24A446 reviewed prelink site"
git push origin HEAD:main 2>&1 | tail -2
echo "probe main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PROBE_STACK_SHIFT_SERIES_DONE"
