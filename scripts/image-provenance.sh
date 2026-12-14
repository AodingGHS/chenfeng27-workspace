#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/image-provenance.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== MR1 / MR2 / MR3 records and the images used ==="
ls -d "$W/build-logs/sm8635"/mr* 2>/dev/null
for d in "$W/build-logs/sm8635"/mr*/; do
  echo "--- $d"
  ls "$d" 2>/dev/null | head -8
done
echo
echo "=== fastboot logs mentioning each image ==="
grep -rn 'Mu-chenfeng-handoff\|Mu-chenfeng-ios27-cpu\|Mu-chenfeng-diag\|Mu-chenfeng.img\|memory-review' "$W/build-logs"/*.log "$W/build-logs"/sm8635/*/*.log 2>/dev/null | grep -i 'fastboot boot\|flash boot\|-i \|image' | head -15
echo
echo "=== build-memory-review.sh (what it changes) ==="
grep -n 'UniXNU.efi\|Mr3.inc\|Menu\|menu\|build.log' "$W/scripts/build-memory-review.sh" 2>/dev/null | head -15
echo
echo "=== each image's UniXNU.efi/menu source (build logs) ==="
grep -rn 'Mu-chenfeng-handoff\|Mu-chenfeng-ios27-cpu' "$W/build-logs"/*/build.log "$W/build-logs"/*/uefi.log 2>/dev/null | head -8
echo "IMAGE_PROVENANCE_DONE"
