#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/commit-uefi-clean.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0

cd "$W/device-repos/UniXNU-chenfeng27"
git add porting.toml
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27: record the clean first-screen UEFI image choice (no diagnostic staging)"
git push origin main 2>&1 | tail -1
cd "$W"
git add STATUS.md build-logs/chenfeng-firstboot/ 2>/dev/null || true
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "phase3: clean first-screen UEFI image and corrected on-device checklist"
git push origin main 2>&1 | tail -1
echo "device: $(git -C "$W/device-repos/UniXNU-chenfeng27" ls-remote origin refs/heads/main | cut -f1)"
echo "workspace: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "public: $(git -C "$HOME/UniXNU-fork" ls-remote origin refs/heads/main | cut -f1)"
echo "COMMIT_UEFI_CLEAN_DONE"
