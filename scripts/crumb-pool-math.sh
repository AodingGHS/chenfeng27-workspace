#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-pool-math.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
L2_SHIFT = 21                      # 2 MiB blocks
L2_INDEX_MASK = 0x3FE00000         # 512 entries * 2 MiB = 1 GiB
PGENTRIES = 512

physBase = 0x8C007C000             # DarwinBoot: pa=0x8C007C000 for va=0xFFFFFFF00427C000
virtBase = 0xFFFFFFF00427C000
slide = 0x7004000 - 0x427c000      # mach header offset from the prelink base
hdr = physBase + slide
memSize = 0x200000000              # Args->MemorySize = WindowSize (owned, 8 GiB)
mem = memSize - slide
n = mem >> L2_SHIFT

def tables(va, entries):
    first = PGENTRIES - ((va & L2_INDEX_MASK) >> L2_SHIFT)
    used = [min(first, entries)]
    left = entries - used[0]
    while left > 0:
        used.append(min(PGENTRIES, left))
        left -= used[-1]
    return used

vp = tables(hdr, n)
kva = tables(virtBase, n)
print('physBase            = %#x' % physBase)
print('virtBase            = %#x' % virtBase)
print('slide               = %#x (%d MiB)' % (slide, slide >> 20))
print('mach header pa      = %#x' % hdr)
print('memSize             = %#x (8 GiB)' % memSize)
print('mapped bytes        = %#x' % mem)
print('2 MiB entries       = %d' % n)
print('V=P  : %d L2 tables, first table %d entries, sizes %s' % (len(vp), vp[0], vp))
print('KVA  : %d L2 tables, first table %d entries, sizes %s' % (len(kva), kva[0], kva))
print('pages needed        = 2 roots + %d + %d = %d' % (len(vp), len(kva), 2 + len(vp) + len(kva)))
print('pool with 16 pages  = 16 -> %s' % ('EXHAUSTED' if 2 + len(vp) + len(kva) > 16 else 'fits'))
print('pool with 34 pages  = 34 -> %s' % ('EXHAUSTED' if 2 + len(vp) + len(kva) > 34 else 'fits'))
l1 = 1 + (mem + (1 << 30) - 1) // (1 << 30)
print("arm_vm_init bound   = 2*(l1_entries+1) = 2*(%d+1) = %d" % (l1, 2 * (l1 + 1)))
PY
echo "CRUMB_POOL_MATH_DONE"
