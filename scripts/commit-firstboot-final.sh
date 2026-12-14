#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/commit-firstboot-final.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0

cd "$W/device-repos/UniXNU-chenfeng27"
git add porting.toml
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27: record the golden first-screen vendor_boot (real kernel, readback verified)"
git push origin main 2>&1 | tail -1
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"

cd "$W"
git add STATUS.md build-logs/ci-private/artifacts/unixnu-chenfeng27-logs-1/ \
        build-logs/firstboot/ 2>/dev/null || true
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "phase3: golden first-screen image from the private mirror (kernel + vendor_boot, verified)"
git push origin main 2>&1 | tail -1
echo "workspace main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo
echo "=== public fork unchanged ==="
git -C "$HOME/UniXNU-fork" ls-remote origin refs/heads/main | cut -f1
echo "COMMIT_FIRSTBOOT_FINAL_DONE"
