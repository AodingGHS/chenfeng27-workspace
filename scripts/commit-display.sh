#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/commit-display.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"

echo "=== device repo: DTS framebuffer node ==="
cd "$W/device-repos/UniXNU-chenfeng27"
git add dts/chenfeng27.dts
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27: describe the early GOP framebuffer (0xe3940000, 1236x2750x32, stride 4944)"
git push origin main 2>&1 | tail -1
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"

echo
echo "=== workspace ==="
cd "$W"
git add ios27/check_display.py ios27/refresh_hardware_reference.py \
        build-logs/sm8635/ios-27.0.1-24A446/display.json \
        build-logs/sm8635/ios-27.0.1-24A446/report.json \
        build-logs/sm8635/ios-27.0.1-24A446/hardware-reference-refresh.json
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "phase3: add the early GOP framebuffer descriptor and its offline validation gate"
git push origin main 2>&1 | tail -1
echo "workspace main: $(git ls-remote origin refs/heads/main | cut -f1)"

echo
echo "=== dispatch CI ==="
"$GH" workflow run "macOS build" -R AodingGHS/UniXNU \
  -f device_repository=AodingGHS/UniXNU-chenfeng27 \
  -f device_ref=main \
  -f defconfig=chenfeng27_defconfig \
  -f steps=kernel \
  -f xcode=26.6 2>&1 | tail -1
sleep 12
"$GH" run list -R AodingGHS/UniXNU --limit 1 --json databaseId,status,displayTitle \
  --jq '.[] | "\(.databaseId)  \(.status)  \(.displayTitle)"'
echo "COMMIT_DISPLAY_DONE"
