#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
cd "$HOME/UniXNU/out/chenfeng/tree" || exit 1

K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
S="$HOME/UniXNU/out/chenfeng/payload/stage/EFI/UniXNU/Payloads/kernel.macho"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"

echo "=== symbols in the built kernel object ==="
llvm-nm --defined-only "$N" 2>/dev/null | grep -E " (_start|_start_first_cpu)$"

echo
echo "=== disassembly at _start and at start_first_cpu (built object) ==="
llvm-objdump -d --start-address=0xfffffff007424488 --stop-address=0xfffffff007424490 "$N" 2>&1 | tail -5
llvm-objdump -d --start-address=0xfffffff00742605c --stop-address=0xfffffff0074260e0 "$N" 2>&1 | tail -40

echo
echo "=== prelinked vs payload-patched kernel, by script ==="
python3 - "$K" "$S" <<'PY'
import hashlib, pathlib, struct, sys
sys.path.insert(0, 'kits/NativePrelink')
import native_prelink as np

def load(path):
    data = pathlib.Path(path).read_bytes()
    meta = np.macho(data)
    syms = np.exports(data, meta)
    return data, meta, syms

def at(data, meta, va, size):
    off = np.backed_offset(meta['segments'], va, size, len(data))
    return data[off:off+size]

def words(data, meta, va, n):
    return struct.unpack('<%dI' % n, at(data, meta, va, 4*n))

for label, path in (('prelinked', sys.argv[1]), ('payload', sys.argv[2])):
    data, meta, syms = load(path)
    names = {n: va for va, ns in syms.items() for n in ns}
    start = names['_start']
    first = names['_start_first_cpu']
    print('---- %s (%s)' % (label, hashlib.sha256(data).hexdigest()[:16]))
    print('   _start            = %#x' % start)
    print('   _start_first_cpu  = %#x' % first)
    e = words(data, meta, start, 1)[0]
    print('   word at _start    = %08x' % e)
    body = words(data, meta, first, 20)
    print('   first 20 words of start_first_cpu:')
    for i in range(0, 20, 4):
        print('      ' + ' '.join('%08x' % w for w in body[i:i+4]))
    print('   crumb entry words: %08x %08x %08x %08x' % body[:4])
PY

echo
echo "=== stage-1 cave in the payload kernel (entry page padding) ==="
python3 - "$S" <<'PY'
import pathlib, struct, sys
sys.path.insert(0, 'kits/NativePrelink')
import native_prelink as np
data = pathlib.Path(sys.argv[1]).read_bytes()
meta = np.macho(data)
names = {n: va for va, ns in np.exports(data, meta).items() for n in ns}
start = names['_start']
cave = start + 0x78
off = np.backed_offset(meta['segments'], cave, 32, len(data))
print('entry %#x -> cave %#x' % (start, cave))
print('  ' + ' '.join('%08x' % w for w in struct.unpack_from('<8I', data, off)))
PY

echo
echo "=== payload kernel sha256 (shipped inside the payload) ==="
sha256sum "$S"
python3 - <<'EOF'
import json, pathlib
d = json.loads((pathlib.Path.home()/"UniXNU/out/chenfeng/payload/payload.json").read_text())
print("payload.json kernel sha256:", d.get("payload_kernel_sha256"))
EOF
echo "CRUMB_VERIFY_DONE"
