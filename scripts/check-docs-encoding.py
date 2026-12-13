#!/usr/bin/env python3
import pathlib
for name in ('ISSUE-UPSTREAM.md', 'STATUS.md', 'HANDOVER.md', 'TEST-PLAN.md', 'IMAGES.md', 'ALTERNATIVES.md'):
    p = pathlib.Path('/mnt/e/新建文件夹 (2)') / name
    try:
        text = p.read_bytes().decode('utf-8')
        print(f'{name:<22} utf-8 ok, {len(text.splitlines()):>4} lines')
    except Exception as exc:
        print(f'{name:<22} ERROR {exc}')
