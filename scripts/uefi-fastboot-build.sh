#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/uefi-fastboot-build.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

cd "$HOME/mu-silicium" || exit 1
echo "=== build the UEFI firmware $(date) ==="
. .venv/bin/activate 2>/dev/null
python3 build_uefi.py -d chenfeng > "$W/build-logs/run/uefi-build.log" 2>&1
echo "build rc=$?"
tail -6 "$W/build-logs/run/uefi-build.log"
ls -l Mu-chenfeng.img 2>/dev/null

if [ -f Mu-chenfeng.img ]; then
  cp -f Mu-chenfeng.img "$W/out/Mu-chenfeng-fastboot.img"
  echo
  echo "=== boot image ==="
  ls -l "$W/out/Mu-chenfeng-fastboot.img"
  sha256sum "$W/out/Mu-chenfeng-fastboot.img"
  echo
  echo "=== does it carry the new string? ==="
  for s in bootonce-bootloader misc-armed DarwinArmFastboot; do
    printf '  %-22s %s\n' "$s" "$(grep -c "$s" Mu-chenfeng.img 2>/dev/null || echo 0)"
  done
  strings Mu-chenfeng.img 2>/dev/null | grep -c "bootonce-bootloader" || true
fi
echo "UEFI_FASTBOOT_BUILD_DONE $(date)"
