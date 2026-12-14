#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/uefi-components.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== component strings in candidate UEFI images ==="
for f in "$W/out/SILICIUM_UEFI.fd" "$W/out/Mu-chenfeng-memory-review3.img" "$W/out/Mu-chenfeng-memory-review2.img" "$W/out/Mu-chenfeng-ios27-cpu.img" "$W/out/Mu-chenfeng-handoff.img"; do
  [ -f "$f" ] || continue
  echo "--- $(basename "$f") ($(stat -c%s "$f") bytes)"
  for s in UniXNURamDiskDxe UniXNULoader UniXNUBootManager GraphicsOutput GopFrameBuffer EntryArg DarwinBoot; do
    if grep -qa -- "$s" "$f" 2>/dev/null; then echo "    found: $s"; fi
  done
done
echo
echo "=== how these images were built (build-logs / scripts references) ==="
grep -rln 'Mu-chenfeng-memory-review3\|Mu-chenfeng-ios27-cpu' "$W/build-logs" "$W/scripts" 2>/dev/null | head -5
echo
echo "=== Mu build output tree ==="
find "$W/chenfeng-mu" -name '*.fd' -o -name 'SILICIUM_UEFI*' 2>/dev/null | head -5
echo "UEFI_COMPONENTS_DONE"
