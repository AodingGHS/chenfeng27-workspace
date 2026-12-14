#!/usr/bin/env bash
# P0-3: build the host replay against the EXACT UefiDecompressLib source the firmware linked.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-3"
B=/home/sx/chenfeng-local/firstboot.G9qMloTC
LOG="$O/build-host.log"
exec >"$LOG" 2>&1
echo "build at $(date -Iseconds)"
echo "Mu tree: $B"
echo
echo "=== the library source digest (what we compile) ==="
sha256sum "$B/mu/Mu_Basecore/MdePkg/Library/BaseUefiDecompressLib/BaseUefiDecompressLib.c" \
          "$B/mu/Mu_Basecore/MdePkg/Library/BaseUefiDecompressLib/BaseUefiDecompressLibInternals.h" \
          "$B/mu/Mu_Basecore/MdePkg/Include/Library/UefiDecompressLib.h"
echo
echo "=== compile ==="
gcc -O2 -g -DMDEPKG_NDEBUG -fshort-wchar \
    -I "$B/mu/Mu_Basecore/MdePkg/Include" \
    -I "$B/mu/Mu_Basecore/MdePkg/Include/X64" \
    -I "$O" \
    "$O/host_replay.c" \
    "$B/mu/Mu_Basecore/MdePkg/Library/BaseUefiDecompressLib/BaseUefiDecompressLib.c" \
    -o "$O/host_replay" 2>&1 | head -40
echo "rc=$?"
ls -l "$O/host_replay" 2>/dev/null
echo
echo "=== smoke test against TianoCompress' own -e output ==="
printf 'P0-3 replay smoke test: UNXNFAT1 host replay against the exact UefiDecompressLib.\n' > /tmp/p0-3-smoke.txt
T=$(mktemp -d /tmp/p0-3-smoke.XXXXXX)
/tmp/p0-3-smoke.txt 2>/dev/null || true
/home/sx/mu-silicium/Mu_Basecore/BaseTools/Source/C/bin/TianoCompress -e --uefi -o "$T/chunk.bin" /tmp/p0-3-smoke.txt >/dev/null 2>&1
python3 - "$T/chunk.bin" "$T/smoke.unxnfat1" "$(stat -c%s /tmp/p0-3-smoke.txt)" <<'PY'
import struct, sys
from pathlib import Path
comp = Path(sys.argv[1]).read_bytes()
size = int(sys.argv[3])
data = bytearray()
data += struct.pack('<8sQII', b'UNXNFAT1', size, 1024*1024, 1)
data += struct.pack('<II', 24 + 8, len(comp))
data += comp
Path(sys.argv[2]).write_bytes(data)
print('smoke packed:', len(data), 'bytes, logical:', size)
PY
"$O/host_replay" "$T/smoke.unxnfat1" "$T/smoke.out" /tmp/p0-3-smoke.txt && echo "SMOKE OK" || echo "SMOKE FAIL"
cmp -s /tmp/p0-3-smoke.txt "$T/smoke.out" && echo "smoke byte-identical: yes" || echo "smoke byte-identical: NO"
rm -rf "$T" /tmp/p0-3-smoke.txt
echo "BUILD_HOST_DONE"
