#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/symbolize2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import subprocess, bisect, pathlib
k = pathlib.Path('/home/sx/UniXNU/out/chenfeng/kernel/kernel.macho')
out = subprocess.run(['/usr/bin/llvm-nm','-n','--defined-only',str(k)], capture_output=True, text=True).stdout
syms = []
for line in out.splitlines():
    parts = line.split()
    if len(parts) == 3:
        try:
            syms.append((int(parts[0], 16), parts[2]))
        except ValueError:
            pass
syms.sort()
addrs = [a for a, _ in syms]
def resolve(addr):
    i = bisect.bisect_right(addrs, addr) - 1
    if i < 0: return '?'
    return f'{syms[i][1]} + 0x{addr - syms[i][0]:x}'
for name, val in (('pc', 0xfffffff007a25bf0), ('lr', 0xfffffff007a25bc4)):
    print(f'{name} 0x{val:x} -> {resolve(val)}')
print()
print('nearest symbols around the fault:')
i = bisect.bisect_right(addrs, 0xfffffff007a25bf0)
for a, n in syms[max(0, i-4):i+2]:
    print(f'  0x{a:x} {n}')
PY
echo "SYMBOLIZE2_DONE"
