#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-adrp.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" <<'PY'
import pathlib, struct, sys
sys.path.insert(0, '/home/sx/UniXNU/out/chenfeng/tree/kits/NativePrelink')
import native_prelink as np

data = pathlib.Path(sys.argv[1]).read_bytes()
segs = np.macho(data)['segments']
PAGE = 0xfffffff004289000

def decode_adrp(word, pc):
    if (word & 0x9F00001F) != 0x90000000:
        return None
    imm = ((word >> 5) & 0x7FFFF) << 2 | ((word >> 29) & 3)
    if imm & (1 << 20):
        imm -= 1 << 21
    return (pc & ~0xFFF) + (imm << 12)

total = 0
hits = []
for s in segs:
    size = min(s['size'], s['filesize'])
    blob = data[s['fileoff']:s['fileoff'] + size]
    for i in range(0, len(blob) - 4, 4):
        word = struct.unpack_from('<I', blob, i)[0]
        t = decode_adrp(word, s['va'] + i)
        if t is None:
            continue
        total += 1
        if t == PAGE:
            hits.append((s['name'], s['va'] + i))
print('adrp instructions decoded: %d' % total)
print('adrp to the string page: %d' % len(hits))
for name, pc in hits[:20]:
    print('   %s %#x' % (name, pc))
PY
echo "ARMCPU_ADRP_DONE"
