#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fault2-symbols3.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
llvm-nm -n --defined-only "$N" > "$W/build-logs/run/nm2.txt" 2>/dev/null
python3 - "$W/build-logs/run/nm2.txt" <<'PY'
import bisect, pathlib, sys
sym = []
for line in pathlib.Path(sys.argv[1]).read_text().splitlines():
    parts = line.split()
    if len(parts) == 3:
        try:
            sym.append((int(parts[0], 16), parts[2]))
        except ValueError:
            pass
sym.sort()
addrs = [a for a, _ in sym]

def where(va, label, shift=0):
    nv = va - shift
    i = bisect.bisect_right(addrs, nv) - 1
    a, n = sym[i]
    print('%-4s prelinked %#x -> noctf %#x = %s +%#x' % (label, va, nv, n, nv - a))

# segment shifts measured from the two segment tables
TEXT_EXEC_SHIFT = 0x884000 - 0x0   # placeholder, computed below
print('=== segment table of the noctf ===')
import subprocess
out = subprocess.run(['llvm-objdump', '--macho', '--segment',
                      '/home/sx/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf'],
                     capture_output=True, text=True).stdout
print(out[:1500])
PY
echo "--- nm-based segment map (from the file headers) ---"
python3 - "$N" <<'PY'
import struct, sys
data = open(sys.argv[1], 'rb').read()
ncmds = struct.unpack_from('<I', data, 16)[0]
at = 32
for _ in range(ncmds):
    cmd, size = struct.unpack_from('<2I', data, at)
    if cmd == 0x19:
        name = data[at+8:at+24].rstrip(b'\0').decode()
        vmaddr, vmsize, fileoff, filesize = struct.unpack_from('<4Q', data, at+24)
        print('%-16s %#x .. %#x' % (name, vmaddr, vmaddr + vmsize))
    at += size
PY
echo "FAULT2_SYMBOLS3_DONE"
