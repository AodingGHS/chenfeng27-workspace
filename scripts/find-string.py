#!/usr/bin/env python3
"""Locate a string in the kernel Mach-O and report its virtual address range."""
import subprocess, sys

KERNEL = '/home/sx/UniXNU/out/chenfeng/kernel/kernel.macho'
BASE = 0xfffffff007004000          # VM_KERNEL_LINK_ADDRESS
needles = sys.argv[1:] or ['NATIVE_UFS dma dump', 'NATIVE_UFS adopt', 'NATIVE_UFS stage1']

data = open(KERNEL, 'rb').read()
print('kernel size:', len(data), 'base: 0x%x' % BASE)
for needle in needles:
    raw = needle.encode()
    pos = data.find(raw)
    if pos < 0:
        print(f'{needle!r}: not found')
        continue
    # __TEXT starts at file offset 0 on this image; the address of a string is BASE + file offset.
    print(f'{needle!r}: file offset 0x{pos:x} -> vaddr ~0x{BASE + pos:x}')
