#!/usr/bin/env python3
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/IMAGES.md')
raw = p.read_bytes()
text = raw.decode('utf-8')
print('utf-8 OK, lines:', len(text.splitlines()))
print('first line:', text.splitlines()[0])
print('image rows:', sum(1 for line in text.splitlines() if line.startswith('| `vb-')))
