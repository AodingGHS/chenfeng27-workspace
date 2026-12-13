#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ls -l "$HOME/UniXNU/out/chenfeng/payload/stage/EFI/UniXNU/Payloads/" 2>/dev/null
python3 - <<'PY'
import pathlib
p = pathlib.Path('/home/sx/UniXNU/out/chenfeng/payload/stage/EFI/UniXNU/Payloads/kernel.macho.adt')
print('adt exists:', p.exists())
if p.exists():
    b = p.read_bytes()
    print('  size        :', len(b))
    print('  RAMDisk     :', b'RAMDisk' in b)
    print('  PackedRAMDisk:', b'PackedRAMDisk' in b)
    print('  memory-map  :', b'memory-map' in b)
PY
echo "ADT_CHECK_DONE"
