#!/usr/bin/env bash
# Resume the twrp-12.1 sync with a stall watchdog: git aborts transfers below
# 2 KB/s for 60 s, repo retries, and we rotate the GitHub route between rounds.
set -u

ROOT="$HOME/twrp12"
WORK="/mnt/e/新建文件夹 (2)"
LOG="$WORK/build-logs/twrp12-sync.log"
ROUTES=(
  "https://github.com"
  "https://gh-proxy.com/https://github.com"
  "https://gitclone.com/github.com"
  "https://ghfast.top/https://github.com"
)
TSU="https://mirrors.tuna.tsinghua.edu.cn/git/AOSP"

mkdir -p "$WORK/build-logs"
exec > >(tee -a "$LOG") 2>&1
echo "=== twrp-12.1 sync resume $(date -Is) ==="

export PATH="$HOME/bin:$PATH"
export REPO_URL="$HOME/git-repo-src"
export REPO_REV=master

# abort crawling transfers instead of waiting hours
git config --global http.lowSpeedLimit 2000
git config --global http.lowSpeedTime 60
git config --global http.postBuffer 524288000

route() {
  local gh="$1"
  git config --global --replace-all url."$TSU".insteadOf "https://android.googlesource.com"
  git config --global --get-regexp '^url\..*https://github' | awk '{print $1}' | while read -r k; do
    git config --global --unset "$k" 2>/dev/null || true
  done
  git config --global url."$gh".insteadOf "https://github.com"
  echo "[$(date +%H:%M:%S)] github route: $gh"
}

cd "$ROOT" || exit 1
for attempt in 1 2 3 4 5 6 7 8; do
  gh="${ROUTES[$(( (attempt - 1) % ${#ROUTES[@]} ))]}"
  route "$gh"
  echo "[$(date +%H:%M:%S)] sync attempt $attempt"
  if repo sync -c -j6 --no-clone-bundle --no-tags; then
    echo "[$(date +%H:%M:%S)] SYNC OK"
    ok=1; break
  fi
  ok=0
  sleep 5
done

if [ "${ok:-0}" != 1 ]; then echo "SYNC FAILED"; exit 1; fi

mkdir -p device/xiaomi
rm -rf device/xiaomi/sm8650
cp -a "$WORK/twrp-device-tree" device/xiaomi/sm8650
echo "device tree:"; ls device/xiaomi/sm8650 | head -6
du -sh "$ROOT"
echo "=== sync resume done $(date -Is) ==="
