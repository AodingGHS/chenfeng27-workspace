#!/usr/bin/env bash
# Commit + push the doc-drift fixes, then append STATUS section 185 (audit remediation matrix).
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/audit-docs.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0

echo "=== chenfeng27: CI.md ==="
cd "$W/device-repos/UniXNU-chenfeng27"
git add CI.md
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27: refresh CI.md to the current build stage (iPhone target, prelink policy is the next stop)"
git push origin main 2>&1 | tail -1

echo "=== sm8635-common: README.md ==="
cd "$W/device-repos/UniXNU-sm8635-common"
git add README.md
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "sm8635: document the UFS iommus/phys and ufsphy/apps_smmu additions in the hardware scope"
git push origin main 2>&1 | tail -1

echo "=== workspace: AI-HANDOFF.md ==="
cd "$W"
git add AI-HANDOFF.md
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "docs: sync AI-HANDOFF section 2/3/7.1 with the iPhone default and the fork's iPhone profile"
git push origin main 2>&1 | tail -1

echo
echo "=== heads ==="
echo "chenfeng27:  $(git -C "$W/device-repos/UniXNU-chenfeng27" rev-parse --short HEAD)"
echo "sm8635:      $(git -C "$W/device-repos/UniXNU-sm8635-common" rev-parse --short HEAD)"
echo "workspace:   $(git -C "$W" rev-parse --short HEAD)"
echo "AUDIT_DOCS_DONE"
