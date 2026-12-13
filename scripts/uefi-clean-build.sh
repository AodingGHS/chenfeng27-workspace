#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/uefi-clean-build.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate 2>/dev/null
python3 build_uefi.py -d chenfeng > "$W/build-logs/run/uefi-clean.log" 2>&1
echo "build rc=$?"
tail -3 "$W/build-logs/run/uefi-clean.log"
if [ -f Mu-chenfeng.img ]; then
  cp -f Mu-chenfeng.img "$W/out/Mu-chenfeng-crumb2.img"
  ls -l "$W/out/Mu-chenfeng-crumb2.img"
  sha256sum "$W/out/Mu-chenfeng-crumb2.img"
fi
echo "UEFI_CLEAN_BUILD_DONE"
