#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-kernel-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"

K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
echo "=== entry symbol in the freshly built kernel ==="
llvm-nm --defined-only "$N" 2>/dev/null | grep -E " (_start|_start_first_cpu|_LowResetVectorBase|_LowExceptionVectorBase)$"

echo
echo "=== LC_UNIXTHREAD entry of the prelinked kernel (what DarwinBoot jumps to) ==="
python3 - "$K" <<'PY'
import struct, sys, hashlib
data = open(sys.argv[1], 'rb').read()

def parse(off, label):
    magic, cputype, cpusub, filetype, ncmds, sizeofcmds, flags, res = struct.unpack_from('<8I', data, off)
    print('%s: magic %#x cputype %#x filetype %d ncmds %d' % (label, magic, cputype, filetype, ncmds))
    at = off + 32
    pc = None
    segs = []
    for _ in range(ncmds):
        cmd, size = struct.unpack_from('<2I', data, at)
        if cmd == 0x19:
            name = data[at+8:at+24].rstrip(b'\0').decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from('<4Q', data, at+24)
            segs.append((name, vmaddr, vmsize, fileoff, filesize))
        elif cmd == 5 and size == 288:
            pc = struct.unpack_from('<Q', data, at+272)[0]
        at += size
    return pc, segs, filetype

pc, segs, ft = parse(0, 'outer')
if ft == 12:
    # fileset: find com.apple.kernel
    at = 32
    for _ in range(struct.unpack_from('<I', data, 16)[0]):
        cmd, size = struct.unpack_from('<2I', data, at)
        if cmd == 0x80000035:
            name_at = struct.unpack_from('<I', data, at+24)[0]
            name = data[at+name_at:data.index(b'\0', at+name_at)].decode()
            if name == 'com.apple.kernel':
                header = struct.unpack_from('<Q', data, at+16)[0]
                mpc, msegs, mft = parse(header, 'com.apple.kernel')
                pc = mpc
                segs = msegs
        at += size

print('entry PC = %#x  (page offset %#x)' % (pc, pc & 0xfff))
seg = next((s for s in segs if s[1] <= pc < s[1] + s[2]), None)
if seg:
    name, vmaddr, vmsize, fileoff, filesize = seg
    print('entry is in %s: vmaddr %#x size %#x fileoff %#x' % (name, vmaddr, vmsize, fileoff))
    foff = fileoff + (pc - vmaddr)
    words = struct.unpack_from('<8I', data, foff)
    print('first words at entry (file offset %#x):' % foff)
    for w in words:
        print('   %08x' % w)
PY

echo
echo "=== disassembly at the entry page of the built kernel ==="
llvm-objdump -d --start-address=0xfffffff007424488 --stop-address=0xfffffff0074244f0 "$N" 2>&1 | tail -40

echo "CRUMB_KERNEL_VERIFY_DONE"
