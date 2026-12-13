#!/usr/bin/env bash
# The probe board reuses the SM8550 SoC, whose ArmCpu driver needs arm64_platform_sleep_hook.
# That symbol is defined by the sheng device patch series, so borrow that single patch.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-sleep-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
SRC="$HOME/UniXNU-sheng/patches/xnu-12377/sheng-platform-sleep.patch"
REPO="$W/device-repos/UniXNU-chenfeng27-probe"

cp -f "$SRC" "$REPO/patches/xnu/sheng-platform-sleep.patch"
cat > "$REPO/patches/xnu/series" <<'SERIES'
# Device-specific XNU patches, applied after the arch, SoC and OS series.
#
# sheng-platform-sleep.patch defines arm64_platform_sleep_hook in osfmk/arm64/cpu.c.
# The reused SM8550 ArmCpu driver references that symbol, and the SM8550 SoC series
# does not carry it (it lives in the sheng device series). Borrowed verbatim for this
# diagnostic stand-in; a real SM8635 port must supply its own platform-sleep glue.
sheng-platform-sleep.patch
SERIES

cd "$REPO"
git add patches/xnu/series patches/xnu/sheng-platform-sleep.patch
git commit -q -m "probe: borrow the sheng platform-sleep patch so ArmCpu links"
git push origin HEAD:main 2>&1 | tail -3
echo "probe main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "=== series ==="
cat patches/xnu/series
echo "PROBE_SLEEP_PATCH_DONE"
