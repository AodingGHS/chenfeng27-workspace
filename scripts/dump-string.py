#!/usr/bin/env python3
"""Dump a text window of the kernel around a virtual address."""
import sys

KERNEL = '/home/sx/UniXNU/out/chenfeng/kernel/kernel.macho'
BASE = 0xfffffff007004000
vaddr = int(sys.argv[1], 16)
span = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0x80
data = open(KERNEL, 'rb').read()
offset = vaddr - BASE
chunk = data[offset:offset + span]
print('vaddr 0x%x -> file offset 0x%x' % (vaddr, offset))
text = chunk.decode('latin1')
print(repr(text))
print('---')
for i in range(0, len(chunk), 32):
    piece = chunk[i:i+32]
    print('%04x  %s' % (i, ''.join(chr(b) if 32 <= b < 127 else '.' for b in piece)))
