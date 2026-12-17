#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/review"
LOG="$O/fat-candidates.log"
exec >"$LOG" 2>&1
echo "FAT candidates at $(date -Iseconds)"
cd "$O/fatfix"
echo "=== 1) current payloads (expect REJECTED) ==="
python3 "$O/check-fat.py" "$W/out/firstboot/ramdisk2.img" "$W/out/firstboot/ramdisk.img" 2>/dev/null
echo
echo "=== 2) candidate repacks of a 94,286,848 B volume (expect mountable) ==="
for spec in "-F 16 -s 4" "-F 16 -s 8" "-F 32 -s 1" "-F 32 -s 2"; do
  img="cand_$(echo "$spec" | tr ' -' '__').img"
  rm -f "$img"
  truncate -s 94286848 "$img" 2>/dev/null
  mkfs.fat $spec -n UNIXNUT "$img" >/dev/null 2>&1
  rc=$?
  if [ "$rc" -eq 0 ]; then
    python3 "$O/check-fat.py" "$img" 2>/dev/null
  else
    echo "  mkfs.fat $spec -> rc=$rc (refused)"
  fi
  rm -f "$img"
done
echo
echo "=== 3) the 16 MiB baseline payload (the one that DID work on device) ==="
find "$W" -name 'payload*.img' -o -name '*16m*.img' 2>/dev/null | grep -v '\.git' | head -5
for f in "$W/out/firstboot/ramdisk-f16-16m.img" "$W/payload/payload.img"; do
  [ -f "$f" ] && python3 "$O/check-fat.py" "$f" 2>/dev/null
done
echo "FAT_CANDIDATES_DONE"
