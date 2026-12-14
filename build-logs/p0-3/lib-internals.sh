#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-3"
B=/home/sx/chenfeng-local/firstboot.G9qMloTC
exec >"$O/lib-internals.log" 2>&1
echo "internals at $(date -Iseconds)"
echo
echo "=== internals header (first 60 lines) ==="
sed -n '1,60p' "$B/mu/Mu_Basecore/MdePkg/Library/BaseUefiDecompressLib/BaseUefiDecompressLibInternals.h" 2>/dev/null
echo
echo "=== external calls in BaseUefiDecompressLib.c ==="
grep -n -oE '\b(SetMem|CopyMem|ZeroMem|CompareMem|AllocatePool|FreePool|DebugPrint|ASSERT_EFI_ERROR|ASSERT)\s*\(' "$B/mu/Mu_Basecore/MdePkg/Library/BaseUefiDecompressLib/BaseUefiDecompressLib.c" 2>/dev/null | sort -u
echo
echo "=== UefiDecompressGetInfo signature ==="
sed -n '670,710p' "$B/mu/Mu_Basecore/MdePkg/Library/BaseUefiDecompressLib/BaseUefiDecompressLib.c" 2>/dev/null
echo
echo "=== the 4 SetMem call sites ==="
grep -n -B 2 -A 2 'SetMem' "$B/mu/Mu_Basecore/MdePkg/Library/BaseUefiDecompressLib/BaseUefiDecompressLib.c" 2>/dev/null | head -30
echo "LIB_INTERNALS_DONE"
