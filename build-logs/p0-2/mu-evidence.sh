#!/usr/bin/env bash
# P0-2: summarize the DarwinBoot variant differences + FV module evidence.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-2"
exec >"$O/mu-evidence.log" 2>&1
H="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg"
C="$W/chenfeng-handoff/DarwinBootPkg"
echo "summary time: $(date -Iseconds)"
echo
echo "=== DarwinBoot.c hunk headers (what regions differ) ==="
diff -u "$H/Driver/DarwinBoot.c" "$C/Driver/DarwinBoot.c" 2>/dev/null | grep -E '^@@' | head -40
echo
echo "=== stat ==="
diff -u "$H/Driver/DarwinBoot.c" "$C/Driver/DarwinBoot.c" 2>/dev/null | grep -c '^[-+]' | sed 's/^/changed lines: /'
echo
echo "=== historical diag build: full build log modules (run/uefi-diag.log) ==="
if [ -f "$W/build-logs/run/uefi-diag.log" ]; then
  grep -o 'Building [^ ]*\.inf' "$W/build-logs/run/uefi-diag.log" 2>/dev/null | sed 's/.*\///' | sort -u | head -25
else
  echo "run/uefi-diag.log MISSING"
  ls "$W/build-logs/run/" 2>/dev/null | head
fi
echo
echo "=== clean firstboot build: modules (corrected extraction) ==="
grep -o 'Building \.\.\. [^ ]*\.inf' "$W/build-logs/chenfeng-firstboot/build.log" 2>/dev/null | sed 's/.*\///' | sort -u | head -30
echo
echo "=== the two UEFI images: shim header + DarwinBoot.efi sizes in the build outputs ==="
ls -l "$W/build-logs/chenfeng-firstboot/DarwinBoot.efi" 2>/dev/null
python3 - <<'PY'
import gzip, struct, hashlib
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
for name in ('Mu-chenfeng-diag.img', 'Mu-chenfeng-firstboot.img'):
    p = W/'out'/name
    d = p.read_bytes()
    ks, = struct.unpack_from('<I', d, 8)
    plain = gzip.decompress(d[4096:4096+ks])
    print(f'{name}: {len(d)} B, shim+fv={len(plain)}, shim base/size={struct.unpack_from("<QQ", plain, 8)}')
PY
echo "MU_EVIDENCE_DONE"
