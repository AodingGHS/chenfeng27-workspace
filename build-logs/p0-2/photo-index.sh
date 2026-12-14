#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-2"
exec >"$O/photo-index.log" 2>&1
echo "photo index at $(date -Iseconds)"
echo
echo "=== logs-shots dir ==="
ls -la "$W/logs-shots/" 2>/dev/null | head -20 || echo "MISSING logs-shots/"
echo
echo "=== any image files mentioning payload/menu/CHENFENG ==="
find "$W" -maxdepth 3 \( -iname '*.jpg' -o -iname '*.png' -o -iname '*.jpeg' \) -newermt '2026-12-09' ! -newermt '2026-12-11' 2>/dev/null | head -20
echo
echo "=== status-91/92/93 (payload-success-era notes) headers ==="
for n in 88 89 90 91 92 93; do
  f="$W/build-logs/status-$n.md"
  [ -f "$f" ] || continue
  echo "--- status-$n.md (first 3 lines)"
  head -3 "$f"
done
echo
echo "=== the photo/inspection index: any file listing image SHAs ==="
grep -rln 'logs-shots\|photo\|截图\|屏幕' "$W/build-logs"/*.log 2>/dev/null | grep -v '/p0-2/' | head -10
echo
echo "=== final-artifacts.log (the artifact manifest of that era) ==="
cat "$W/build-logs/final-artifacts.log" 2>/dev/null | head -40
echo "PHOTO_INDEX_DONE"
