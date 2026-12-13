#!/usr/bin/env python3
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/HANDOVER.md')
text = p.read_bytes().decode('utf-8')
print('lines:', len(text.splitlines()))
for line in text.splitlines():
    if 'vb-' in line and line.startswith('|'):
        print(line)
