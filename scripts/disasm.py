#!/usr/bin/env python3
"""Disassemble a window around a kernel pc."""
import subprocess, sys

KERNEL = '/home/sx/UniXNU/out/chenfeng/kernel/kernel.macho'
pc = int(sys.argv[1], 16)
span = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0x60
start, stop = pc - span, pc + span
out = subprocess.run(['llvm-objdump', '-d', f'--start-address={start}', f'--stop-address={stop}', KERNEL],
                     capture_output=True, text=True).stdout
for line in out.splitlines():
    marker = '  <-- FAULT' if f'{pc:x}' in line.lower() else ''
    print(line, marker if marker else '')
