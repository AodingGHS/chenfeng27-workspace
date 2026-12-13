#!/usr/bin/env python3
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/TEST-PLAN.md')
raw = p.read_bytes()
print('bytes:', len(raw))
print('first 80 bytes:', raw[:80])
try:
    text = raw.decode('utf-8')
    print('utf-8 decode: OK')
    print('first line:', text.splitlines()[0])
except UnicodeDecodeError as e:
    print('utf-8 decode failed:', e)
    text = raw.decode('gbk', 'replace')
    print('gbk fallback first line:', text.splitlines()[0])
    p.write_text(text, encoding='utf-8')
    print('rewritten as utf-8')
