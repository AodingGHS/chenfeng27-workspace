#!/usr/bin/env python3
import pathlib
base = pathlib.Path('/mnt/e/新建文件夹 (2)')
for name in ('HANDOVER.md', 'IMAGES.md', 'STATUS.md', 'REVIEW2.md', 'TEST-PLAN.md', 'ISSUE-UPSTREAM.md',
             'ANALYSIS.md', 'ALTERNATIVES.md', 'REVIEW.md', 'RESTORE-ANDROID.md'):
    p = base / name
    try:
        text = p.read_bytes().decode('utf-8')
        print(f'{name:<22} ok  {len(text.splitlines()):>5} lines')
    except Exception as exc:
        print(f'{name:<22} ERROR {exc}')
