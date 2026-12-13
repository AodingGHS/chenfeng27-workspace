#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-patch-consolidate.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
P="$HOME/UniXNU/patches/xnu"

echo "=== which patches touch our three files ==="
for f in osfmk/arm/pmap/pmap.h osfmk/arm64/start.s osfmk/arm64/genassym.c; do
  echo "--- $f"
  grep -l "b/$f" "$P"/*.patch 2>/dev/null | sed "s#$P/##"
done

echo
echo "=== fold everything into one patch ==="
rm -f "$P/native-4k-bootstrap-capacity.patch" "$P/zzzz-chenfeng-kcrumb.patch" "$P/zzzz-chenfeng-bootpt.patch"
cd "$HOME/UniXNU/out/chenfeng/tree" || exit 1
python3 scripts/save-xnu-patch.py zzzz-chenfeng-entry.patch \
  osfmk/arm/pmap/pmap.h osfmk/arm64/start.s osfmk/arm64/genassym.c || exit 1
echo "lines: $(wc -l < "$P/zzzz-chenfeng-entry.patch")"

echo
echo "=== dry-run the build's own patch loop against the tree ==="
fail=0
for patch in "$P"/*.patch; do
  if ! git -C "$X" apply --reverse --check "$patch" >/dev/null 2>&1; then
    if git -C "$X" apply --check "$patch" >/dev/null 2>&1; then
      echo "FORWARD-APPLIES (would be applied again): $(basename "$patch")"
    else
      echo "BROKEN: $(basename "$patch")"
      fail=1
    fi
  fi
done
echo "broken patches: $fail"
echo "CRUMB_PATCH_CONSOLIDATE_DONE"
