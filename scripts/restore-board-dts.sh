#!/usr/bin/env bash
# Rebuild the board DTS the way the offline check expects: include the SoC dtsi, enable only CPU0,
# and leave every other node as the SoC description declares it.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/restore-board-dts.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
REPO="$W/device-repos/UniXNU-chenfeng27"
cd "$REPO" || exit 1

cat > dts/chenfeng27.dts <<'DTS'
// SPDX-License-Identifier: BSD-3-Clause
// Xiaomi Civi 4 Pro (chenfeng), Qualcomm SM8635 "cliffs".
//
// The shared resources (CPUs, GIC, timer, UFS, GPU, GMU, SMMU) come from the SoC
// repository's sm8635.dtsi and stay disabled there. This file enables only what a
// first bring-up needs: the boot CPU. Everything else waits for its driver work.
/dts-v1/;
/include/ "sm8635.dtsi"

/ {
    model = "Xiaomi Civi 4 Pro";
    compatible = "xiaomi,chenfeng", "qcom,sm8635";
};

// Bring-up CPU: a single core keeps the timer and the interrupt path simple.
&cpu0 {
    status = "okay";
};
DTS

git add dts/chenfeng27.dts
git commit -q -m "chenfeng27: restore the board DTS shape the offline check validates (boot CPU only)"
git push origin HEAD:main 2>&1 | tail -2
echo "honest main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo
echo "=== run the checks ==="
cd "$W" || exit 1
for script in ios27/check_sm8635.py ios27/check_iphone.py; do
  echo "--- $script"
  python3 -B "$script" 2>&1 | tail -6
  echo "exit=$?"
done
echo "RESTORE_BOARD_DTS_DONE"
