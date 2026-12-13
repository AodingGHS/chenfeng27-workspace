#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-find-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$HOME/UniXNU/out/chenfeng/tree" || exit 1
python3 - "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" <<'PY'
import pathlib, struct, sys
sys.path.insert(0, 'kits/NativePrelink')
import native_prelink as np

data = pathlib.Path(sys.argv[1]).read_bytes()
meta = np.macho(data)
segs = meta['segments']
needle = b'CPU configuration in device tree is invalid'
hits = []
at = data.find(needle)
while at >= 0:
    hits.append(at)
    at = data.find(needle, at + 1)
print('string occurrences (file offsets):', [hex(h) for h in hits])

def va_of(off):
    for s in segs:
        if s['fileoff'] <= off < s['fileoff'] + s['filesize']:
            return s['va'] + (off - s['fileoff']), s['name']
    return None, None

str_vas = []
for h in hits:
    va, name = va_of(h)
    print('  offset %#x -> va %#x in %s' % (h, va, name))
    str_vas.append(va)

# scan __PLK_TEXT_EXEC and __TEXT_EXEC for adrp+add referencing those pages
def decode_adrp(word, pc):
    if (word & 0x9F00001F) != 0x90000000:
        return None
    imm = ((word >> 5) & 0x7FFFF) << 2 | ((word >> 29) & 3)
    if imm & (1 << 20):
        imm -= 1 << 21
    return (pc & ~0xFFF) + (imm << 12)

def decode_add_imm(word):
    if (word & 0xFFC00000) != 0x91000000:
        return None
    return (word >> 10) & 0xFFF, (word & 0x1F)

targets = set(str_vas)
for s in segs:
    if s['name'] not in ('__TEXT_EXEC', '__PLK_TEXT_EXEC', '__PRELINK_TEXT'):
        continue
    base, size, foff = s['va'], min(s['size'], s['filesize']), s['fileoff']
    blob = data[foff:foff + size]
    found = []
    for i in range(0, len(blob) - 8, 4):
        pc = base + i
        page = decode_adrp(struct.unpack_from('<I', blob, i)[0], pc)
        if page is None:
            continue
        add = decode_add_imm(struct.unpack_from('<I', blob, i + 4)[0])
        if not add:
            continue
        imm, rd = add
        if page + imm in targets:
            found.append((pc, page + imm))
    if found:
        print('references in %s: %s' % (s['name'], [(hex(a), hex(b)) for a, b in found]))
PY
echo "ARMCPU_FIND_CHECK_DONE"
