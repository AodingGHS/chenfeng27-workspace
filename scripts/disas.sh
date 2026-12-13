#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
START="${1:-0xfffffff005986900}"
STOP="${2:-0xfffffff005986e80}"
LOG="$W/build-logs/disas-${START}-${STOP}.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed"
RUN="$W/build-logs/run"
mkdir -p "$RUN"

python3 - "$K" "$START" "$STOP" > "$RUN/words.txt" <<'PY'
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
    print(', '.join('0x%02x' % b for b in blob[i:i + 4]))
PY

llvm-mc --disassemble -triple=aarch64 < "$RUN/words.txt" > "$RUN/out.txt" 2>/dev/null

python3 - "$START" "$RUN/words.txt" "$RUN/out.txt" <<'PY'
import pathlib, sys
base = int(sys.argv[1], 0)
words = [l for l in pathlib.Path(sys.argv[2]).read_text().splitlines() if l.strip()]
out = [l.strip() for l in pathlib.Path(sys.argv[3]).read_text().splitlines()]
instrs = [l for l in out if l and not l.startswith('.')]
print('words: %d   instructions: %d' % (len(words), len(instrs)))
for i, ins in enumerate(instrs):
    print('%012x: %s' % (base + i * 4, ins))
PY
echo "DISAS_DONE"
