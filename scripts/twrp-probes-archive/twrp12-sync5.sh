#!/usr/bin/env bash
# The manifest project itself is a tiny GitHub repo whose fetch keeps failing and
# aborts every sync before any project is updated. Pin it to a local bare copy.
set -u

ROOT="$HOME/twrp12"
WORK="/mnt/e/新建文件夹 (2)"
LOG="$WORK/build-logs/twrp12-sync.log"
BARE="$HOME/twrp12-mf.git"
ROUTES=(
  "https://github.com"
  "https://gh-proxy.com/https://github.com"
  "https://gitclone.com/github.com"
  "https://ghfast.top/https://github.com"
)
TSU="https://mirrors.tuna.tsinghua.edu.cn/git/AOSP"

mkdir -p "$WORK/build-logs"
exec > >(tee -a "$LOG") 2>&1
echo "=== pin manifest + resume sync $(date -Is) ==="

pkill -f 'repo sync' 2>/dev/null || true
pkill -f 'git fetch' 2>/dev/null || true
pkill -f 'git-remote-https' 2>/dev/null || true
sleep 2

cd "$ROOT" || exit 1
echo "size before: $(du -sh . | cut -f1)"
ls .repo/manifests | head -3

# local bare copy of the manifest repo, then point manifests.git at it
rm -rf "$BARE"
git clone --bare .repo/manifests "$BARE" 2>&1 | tail -2
# repo asks for the branch it was initialised with; make sure the local copy has it
git -C "$BARE" update-ref refs/heads/twrp-12.1 HEAD 2>/dev/null || true
git -C "$BARE" show-ref | head -5
git -C .repo/manifests.git remote set-url origin "$BARE"
git -C .repo/manifests.git remote -v | head -2

git config --global http.lowSpeedLimit 2000
git config --global http.lowSpeedTime 60

route() {
  git config --global --replace-all url."$TSU".insteadOf "https://android.googlesource.com"
  git config --global --get-regexp '^url\..*https://github' | awk '{print $1}' | while read -r k; do
    git config --global --unset "$k" 2>/dev/null || true
  done
  git config --global url."$1".insteadOf "https://github.com"
  echo "[$(date +%H:%M:%S)] github route: $1"
}

export PATH="$HOME/bin:$PATH"
export REPO_URL="$HOME/git-repo-src"
export REPO_REV=master

ok=0
for attempt in 1 2 3 4 5 6; do
  route "${ROUTES[$(( (attempt - 1) % ${#ROUTES[@]} ))]}"
  echo "[$(date +%H:%M:%S)] sync attempt $attempt"
  if repo sync -c -j6 --no-clone-bundle --no-tags; then ok=1; break; fi
  sleep 5
done
[ "$ok" = 1 ] || { echo "SYNC FAILED"; exit 1; }

echo "effective projects: $(repo list | wc -l)"
mkdir -p device/xiaomi
rm -rf device/xiaomi/sm8650
cp -a "$WORK/twrp-device-tree" device/xiaomi/sm8650
echo "size after: $(du -sh . | cut -f1)"
echo "=== sync done $(date -Is) ==="
