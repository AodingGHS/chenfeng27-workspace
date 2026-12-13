#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/boot-progress-deps.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
OS="$HOME/UniXNU/profiles/os/ipados-27.0.1-24A446/patches/xnu"
echo "=== OS series (patches touching bsd_init.c or boot progress) ==="
cat "$OS/series" | grep -v '^#' | head -40
echo
echo "=== zzz-boot-progress.patch: files and bsd_init hunk ==="
for p in "$OS"/*.patch; do
  grep -q 'bsd_init.c' "$p" 2>/dev/null || continue
  echo "--- $(basename "$p")"
  awk '/^diff --git a\/bsd\/kern\/bsd_init.c/{f=1} f' "$p" | head -45
  echo
done
echo
echo "=== which patches add boot_progress_ symbols ==="
grep -rln 'boot_progress' "$OS" "$HOME/UniXNU/patches/xnu-12377" 2>/dev/null | head -10
echo "BOOT_PROGRESS_DEPS_DONE"
