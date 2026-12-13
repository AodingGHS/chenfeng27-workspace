#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/check-pkgs.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/mu-silicium" || exit 1
for f in \
  "Mu_Basecore/MdeModulePkg/Universal/Disk/DiskIoDxe/DiskIoDxe.inf" \
  "Mu_Basecore/FatPkg/EnhancedFatDxe/Fat.inf" \
  "Common/Mu/FatPkg/EnhancedFatDxe/Fat.inf" \
  "Mu_Basecore/MdePkg/Library/DxeHobLib/DxeHobLib.inf" \
  "Mu_Basecore/MdePkg/Library/BaseFdtLib/BaseFdtLib.inf" ; do
  if [ -f "$f" ]; then echo "FOUND  $f"; else echo "MISSING $f"; fi
done
echo "== any Fat.inf under repo =="
find . -name "Fat.inf" -not -path "./Build/*" 2>/dev/null | head -5
echo "== FatPkg dirs =="
ls -d */FatPkg */*/FatPkg 2>/dev/null | head
echo "== PartitionDxe =="
find . -name "PartitionDxe.inf" -not -path "./Build/*" | head -3
echo "CHECK_PKGS_DONE"
