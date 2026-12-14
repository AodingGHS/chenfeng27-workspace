#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-3"
B=/home/sx/chenfeng-local/firstboot.G9qMloTC
exec >"$O/lib-inspect.log" 2>&1
echo "inspect at $(date -Iseconds)"
echo
echo "=== BaseUefiDecompressLib.inf ==="
cat "$B/mu/Mu_Basecore/MdePkg/Library/BaseUefiDecompressLib/BaseUefiDecompressLib.inf" 2>/dev/null
echo
echo "=== the .c files + sizes ==="
ls -l "$B/mu/Mu_Basecore/MdePkg/Library/BaseUefiDecompressLib/"*.c
echo
echo "=== includes used by BaseUefiDecompressLib.c ==="
grep -n '#include' "$B/mu/Mu_Basecore/MdePkg/Library/BaseUefiDecompressLib/BaseUefiDecompressLib.c" 2>/dev/null
echo
echo "=== the exported API (UefiDecompress / UefiDecompressGetInfo) ==="
grep -n -A 12 'UefiDecompress (' "$B/mu/Mu_Basecore/MdePkg/Library/BaseUefiDecompressLib/BaseUefiDecompressLib.c" 2>/dev/null | head -25
echo
echo "=== BaseLib / BaseMemoryLib functions the library references ==="
grep -oE '\b(CopyMem|ZeroMem|CompareMem|SetMem|AllocatePool|AllocateZeroPool|FreePool|ASSERT_EFI_ERROR|DEBUG|PcdGet[0-9A-Za-z]*)\b' \
  "$B/mu/Mu_Basecore/MdePkg/Library/BaseUefiDecompressLib/"*.c "$B/mu/Mu_Basecore/MdePkg/Library/BaseUefiDecompressLib/"*.h 2>/dev/null | sort | uniq -c
echo
echo "=== the Tiano/UEFI decompress internal entry points ==="
grep -n 'UefiDecompressGetInfo\|UefiDecompress\b' "$B/mu/Mu_Basecore/MdePkg/Library/BaseUefiDecompressLib/BaseUefiDecompressLib.c" 2>/dev/null | head -8
echo "LIB_INSPECT_DONE"
