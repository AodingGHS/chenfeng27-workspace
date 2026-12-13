#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe18.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
B="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837"
ls -la "$B"/mach.development.bcm2837* 2>/dev/null | head
echo
NM=$(command -v llvm-nm || command -v nm)
echo "nm=$NM"
"$NM" -n "$B/mach.development.bcm2837.unstripped" 2>/dev/null | grep -E " (_start|LowResetVectorBase|LowExceptionVectorBase|start_first_cpu|arm_init)$"
echo
echo "=== entry point from LC_MAIN of the unstripped kernel ==="
python3 - "$B/mach.development.bcm2837.unstripped" <<'PY'
import struct, sys
data = open(sys.argv[1],'rb').read()
magic, cputype, cpusub, filetype, ncmds, sizeofcmds, flags, res = struct.unpack_from('<8I', data, 0)
print('magic %#x filetype %d ncmds %d' % (magic, filetype, ncmds))
at = 32
for _ in range(ncmds):
    cmd, size = struct.unpack_from('<2I', data, at)
    if cmd == 0x80000028:  # LC_MAIN
        entryoff, stack = struct.unpack_from('<2Q', data, at+8)
        print('LC_MAIN entryoff=%#x stack=%#x' % (entryoff, stack))
    if cmd in (0x19, 0x1):  # LC_SEGMENT_64
        name = data[at+8:at+24].rstrip(b'\0').decode()
        vmaddr, vmsize, fileoff, filesize = struct.unpack_from('<4Q', data, at+24)
        if name == '__TEXT': print('__TEXT vmaddr=%#x vmsize=%#x fileoff=%#x filesize=%#x' % (vmaddr, vmsize, fileoff, filesize))
    at += size
PY
echo "CRUMB_PROBE18_DONE"
