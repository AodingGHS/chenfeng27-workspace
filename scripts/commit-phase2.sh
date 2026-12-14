#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/commit-phase2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"

echo "=== CI run 49160421300 status ==="
"$GH" run view 49160421300 -R AodingGHS/UniXNU --json status,conclusion --jq '.status + "  " + (.conclusion // "-")' 2>&1

echo
echo "=== commit workspace + device repos ==="
cd "$W"
git add ios27/check_adt_memory.py ios27/check_ci_identity.py ios27/test_ci_identity.py \
        ios27/refresh_hardware_reference.py ios27/dump_macho_layout.py \
        build-logs/sm8635/ios-27.0.1-24A446/hardware.dtb \
        build-logs/sm8635/ios-27.0.1-24A446/hardware-reference-refresh.json \
        build-logs/sm8635/ios-27.0.1-24A446/report.json \
        build-logs/ci-macos/iphone-24A446-green.log
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "phase2: add the /memory node, regenerate the ADT baseline, dump the kernel layout, and refresh the identity controls"
git push origin main 2>&1 | tail -1
echo "workspace main: $(git ls-remote origin refs/heads/main | cut -f1)"

cd "$W/device-repos/UniXNU-chenfeng27"
git add dts/chenfeng27.dts
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27: add the MR3-anchored 8 GiB /memory node for the ADT handoff"
git push origin main 2>&1 | tail -1
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "COMMIT_PHASE2_DONE"
