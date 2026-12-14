#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-3"
B=/home/sx/chenfeng-local/firstboot.G9qMloTC
exec >"$O/api-inspect.log" 2>&1
echo "api at $(date -Iseconds)"
echo
echo "=== UefiDecompressLib.h API ==="
grep -n -B 2 -A 10 'UefiDecompressGetInfo\|UefiDecompress (' "$B/mu/Mu_Basecore/MdePkg/Include/Library/UefiDecompressLib.h" 2>/dev/null | head -40
echo
echo "=== DebugLib.h ASSERT handling ==="
grep -n 'ASSERT\|MDEPKG_NDEBUG' "$B/mu/Mu_Basecore/MdePkg/Include/Library/DebugLib.h" 2>/dev/null | head -10
echo
echo "=== Base.h chain: what ProcessorBind resolves to ==="
ls "$B/mu/Mu_Basecore/MdePkg/Include/X64/ProcessorBind.h" 2>/dev/null
ls "$B/mu/Mu_Basecore/MdePkg/Include/Base.h" 2>/dev/null
echo
echo "=== UefiDecompressLib.h path ==="
ls -l "$B/mu/Mu_Basecore/MdePkg/Include/Library/UefiDecompressLib.h" 2>/dev/null
echo "API_INSPECT_DONE"
