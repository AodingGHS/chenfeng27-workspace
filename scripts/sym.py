#!/usr/bin/env python3
"""Symbolize a kernel pc against the built kernel's symbol table."""
import subprocess, sys

KERNEL = '/home/sx/UniXNU/out/chenfeng/kernel/kernel.macho'
targets = sys.argv[1:] or ['fffffff007a27fe0', 'fffffff007a27fe0']
print('kernel:', KERNEL)
print('image base: 0xfffffff007004000 (VM_KERNEL_LINK_ADDRESS)')

out = subprocess.run(['llvm-nm', '-n', KERNEL], capture_output=True, text=True).stdout
symbols = []
for line in out.splitlines():
    parts = line.split()
    if len(parts) < 3:
        continue
    try:
        addr = int(parts[0], 16)
    except ValueError:
        continue
    symbols.append((addr, parts[2]))
symbols.sort()

for target in targets:
    pc = int(target, 16)
    before = None
    after = None
    for addr, name in symbols:
        if addr <= pc:
            before = (addr, name)
        elif after is None:
            after = (addr, name)
            break
    if not before:
        print(f'0x{pc:x}: no symbol'); continue
    addr, name = before
    print(f'0x{pc:x} = {name} + 0x{pc - addr:x}   (symbol at 0x{addr:x})')
    if after:
        print(f'   next: {after[1]} at 0x{after[0]:x}  (<= 0x{after[0]-addr:x} bytes)')
