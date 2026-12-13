#!/usr/bin/env bash
# Authorized target build: 1) publish the iPhone OS profile into the fork, 2) commit the device
# repo's working-tree changes (os_profile switch + profile inputs + README), 3) dispatch the
# macOS kernel build for the iPhone target.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/target-dispatch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
DEVICE="$W/device-repos/UniXNU-chenfeng27"
FORK="$HOME/UniXNU-fork"

echo "=== 1) sync the iPhone profile into the fork and push ==="
cd "$FORK"
rm -rf profiles/os/ios-27.0.1-24A446
mkdir -p profiles/os/ios-27.0.1-24A446
cp -a "$DEVICE/profiles/os/ios-27.0.1-24A446/." profiles/os/ios-27.0.1-24A446/
git add profiles/os/ios-27.0.1-24A446
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "profiles: add the iPhone 27.0.1 (24A446) OS profile from the chenfeng27 device repository"
git push origin main 2>&1 | tail -2
echo "fork main: $(git ls-remote origin refs/heads/main | cut -f1)"
FORK_SHA=$(git rev-parse HEAD)

echo
echo "=== 2) commit the device repository working-tree changes and push ==="
cd "$DEVICE"
git add board.toml README.md profiles/os/ios-27.0.1-24A446/profile.toml
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27: select the iPhone 27.0.1 target by default and pin its build inputs"
git push origin main 2>&1 | tail -2
DEVICE_SHA=$(git rev-parse HEAD)
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"
git status --short

echo
echo "=== 3) dispatch the macOS kernel build ==="
"$GH" workflow run "macOS build" -R AodingGHS/UniXNU \
  -f device_repository=AodingGHS/UniXNU-chenfeng27 \
  -f device_ref=main \
  -f defconfig=chenfeng27_defconfig \
  -f steps=kernel \
  -f xcode=26.6 2>&1 | tail -2
sleep 12
"$GH" run list -R AodingGHS/UniXNU --limit 3 --json databaseId,status,displayTitle \
  --jq '.[] | "\(.databaseId)  \(.status)  \(.displayTitle)"'
echo "TARGET_DISPATCH_DONE fork=$FORK_SHA device=$DEVICE_SHA"
