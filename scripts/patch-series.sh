#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/patch-series.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
UP="$HOME/chenfeng-local/drivers/ShengUfs-src"
LOC="$HOME/chenfeng-local/drivers/NativeUfs"
REPO="$HOME/chenfeng-local/review-ufs"
rm -rf "$REPO"
mkdir -p "$REPO"
cd "$REPO" || exit 1
git init -q .
git config user.email review@local
git config user.name review

echo "=== commit 1: upstream 8f7ea0f2 ==="
cp -a "$UP"/. "$REPO"/
rm -rf "$REPO/.git/../.git" 2>/dev/null || true
cd "$REPO" && rm -rf .git && git init -q . && git config user.email review@local && git config user.name review
rm -rf "$REPO/.git-tmp"
cp -a "$UP"/* "$REPO"/
git add -A
git commit -q -m "upstream: UniXNU/ShengUfs 8f7ea0f20edef952a62233275c2e1ac659f281e2" || echo "commit1 failed"
echo "files: $(git ls-files | wc -l)"

echo
echo "=== commit 2: chenfeng adaptation + fixes ==="
rm -rf "$REPO"/NativeUfs.cpp "$REPO"/SmmuTakeover.h
cp -f "$LOC/NativeUfs.cpp" "$REPO/NativeUfs.cpp"
cp -f "$LOC/SmmuTakeover.h" "$REPO/SmmuTakeover.h"
git add -A
git commit -q -m "chenfeng: adapt to the Civi 4 Pro (SM8635): qcom,ufshc match, IOPlatformDevice provider, early-boot DMA sizing, SMMU stream takeover, diagnostics behind boot args, and review fixes"
git log --oneline | head -3

echo
echo "=== patch export ==="
git format-patch -1 --stdout > "$W/chenfeng-ufs.patch"
wc -l "$W/chenfeng-ufs.patch"
echo
echo "=== final diffstat vs upstream ==="
git diff --stat HEAD~1 HEAD
echo "PATCH_SERIES_DONE"
