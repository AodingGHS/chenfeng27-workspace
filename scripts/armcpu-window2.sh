#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-window2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" <<'PY'
import pathlib, struct, sys
sys.path.insert(0, '/home/sx/UniXNU/out/chenfeng/tree/kits/NativePrelink')
import native_prelink as np

data = pathlib.Path(sys.argv[1]).read_bytes()
segs = np.macho(data)['segments']
for SLIDE in (0x1000000, -0x1000000, 0, 0x2000000):
    STRING = (0xfffffff004289e45 + SLIDE) & 0xFFFFFFFFFFFFFFFF
    PAGE = STRING & ~0xFFF

    def adrp(word, pc):
        if (word & 0x9F00001F) != 0x90000000:
            return None, None
        imm = ((word >> 5) & 0x7FFFF) << 2 | ((word >> 29) & 3)
        if imm & (1 << 20):
            imm -= 1 << 21
        return (pc & ~0xFFF) + (imm << 12), word & 0x1F

    def add_imm(word):
        if (word & 0xFFC00000) != 0x91000000:
            return None
        return (word >> 10) & 0xFFF, (word >> 5) & 0x1F

    found = []
    for s in segs:
        size = min(s['size'], s['filesize'])
        blob = data[s['fileoff']:s['fileoff'] + size]
        n = len(blob) // 4
        for i in range(n):
            word = struct.unpack_from('<I', blob, i * 4)[0]
            target, rd = adrp(word, s['va'] + i * 4)
            if target != PAGE:
                continue
            for j in range(i + 1, min(i + 9, n)):
                a = add_imm(struct.unpack_from('<I', blob, j * 4)[0])
                if a and a[1] == rd and PAGE + a[0] == STRING:
                    found.append((s['name'], s['va'] + i * 4))
                    break
    print('slide %+#x -> string %#x: %d reference(s)' % (SLIDE, STRING, len(found)))
    for name, pc in found[:5]:
        print('    %s %#x' % (name, pc))
PY
echo "ARMCPU_WINDOW2_DONE"
