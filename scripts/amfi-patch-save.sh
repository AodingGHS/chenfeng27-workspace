#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/amfi-patch-save.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
cd "$T" || exit 1
echo "=== current kernel-side changes ==="
git -C "$T/.cache/xnu-work" status --porcelain -- osfmk/arm64/arm_vm_init.c libkern/amfi/amfi.c
echo
echo "=== save as zzzz-chenfeng-amfi.patch ==="
python3 scripts/save-xnu-patch.py zzzz-chenfeng-amfi.patch \
  osfmk/arm64/arm_vm_init.c libkern/amfi/amfi.c || exit 1
cp -f "$T/patches/xnu/zzzz-chenfeng-amfi.patch" "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-amfi.patch" 2>/dev/null || true
echo "lines: $(wc -l < "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-amfi.patch")"
echo
echo "=== hunks ==="
grep -n "^diff --git\|^@@" "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-amfi.patch"
echo
echo "=== dry-run the build's patch loop ==="
fail=0
for patch in "$HOME/UniXNU/patches/xnu"/*.patch; do
  if ! git -C "$T/.cache/xnu-work" apply --reverse --check "$patch" >/dev/null 2>&1; then
    if git -C "$T/.cache/xnu-work" apply --check "$patch" >/dev/null 2>&1; then
      echo "forward-applies: $(basename "$patch")"
    else
      echo "BROKEN: $(basename "$patch")"
      fail=1
    fi
  fi
done
echo "broken: $fail"
echo "AMFI_PATCH_SAVE_DONE"
