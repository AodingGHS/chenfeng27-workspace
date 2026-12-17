#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/uefi-inventory.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== local UEFI / boot images ==="
ls -l "$W/out/SILICIUM_UEFI.fd" "$W/out"/Mu-chenfeng*.img 2>/dev/null
echo
echo "=== sha256 of the candidates ==="
sha256sum "$W/out/SILICIUM_UEFI.fd" "$W/out"/Mu-chenfeng*.img 2>/dev/null
echo
echo "=== required component strings in the firmware volume ==="
for f in "$W/out/SILICIUM_UEFI.fd" "$W/out"/Mu-chenfeng*.img; do
  [ -f "$f" ] || continue
  echo "--- $(basename "$f")"
  for s in UniXNURamDiskDxe UniXNULoader GopFrameBuffer GraphicsOutput SEC EntryArg 'gBS->HandleProtocol'; do
    if grep -qa "$s" "$f" 2>/dev/null; then echo "    found: $s"; fi
  done
done
echo
echo "=== Mu build tree firmware volume ==="
find "$W/chenfeng-mu/Build" -name '*.fd' 2>/dev/null | head -5
echo
echo "=== the board's firmware section (board.toml) ==="
grep -n -A 10 'firmware' "$W/device-repos/UniXNU-chenfeng27/board.toml" | head -15
echo "UEFI_INVENTORY_DONE"
