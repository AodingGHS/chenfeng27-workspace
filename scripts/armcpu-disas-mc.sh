#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-disas-mc.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed"
python3 - "$K" "${1:-0xfffffff005986900}" "${2:-0xfffffff005986e80}" <<'PY' > "$W/build-logs/run/disas_words.txt" 2>/dev/null
import pathlib, struct, sys
data = pathlib.Path(sys.argv[1]).read_bytes()
start, stop = int(sys.argv[2], 0), int(sys.argv[3], 0)
ncmds = struct.unpack_from('<I', data, 16)[0]
segs, at = [], 32
for _ in range(ncmds):
    cmd, size = struct.unpack_from('<2I', data, at)
    if cmd == 0x19:
        name = data[at+8:at+24].rstrip(b'\0').decode()
        vmaddr, vmsize, fileoff, filesize = struct.unpack_from('<4Q', data, at+24)
        segs.append((name, vmaddr, vmsize, fileoff, filesize))
    at += size
def foff(va):
    for name, vmaddr, vmsize, fileoff, filesize in segs:
        if vmaddr <= va < vmaddr + filesize:
            return fileoff + (va - vmaddr)
    raise SystemExit('VA %#x not file-backed' % va)
blob = data[foff(start):foff(stop)]
for i in range(0, len(blob) - 3, 4):
    w = blob[i:i+4]
    print(', '.join('0x%02x' % b for b in w))
PY
llvm-mc --disassemble -triple=aarch64 < "$W/build-logs/run/disas_words.txt" > "$W/build-logs/run/disas_out.txt" 2>/dev/null
python3 - <<'PY'
import pathlib
start = 0xfffffff005986900 if len(__import__('sys').argv) < 2 else 0
PY
python3 - "${1:-0xfffffff005986900}" <<'PY'
import pathlib, sys
base = int(sys.argv[1], 0)
words = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/run/disas_words.txt').read_text().splitlines()
out = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/run/disas_out.txt').read_text().splitlines()
instrs = [l.strip() for l in out if l.strip() and not l.strip().startswith('.')]
for i, ins in enumerate(instrs):
    print('%#x: %s' % (base + i * 4, ins))
PY
echo "ARMCPU_DISAS_MC_DONE"
