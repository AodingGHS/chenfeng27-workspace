#!/usr/bin/env python3
"""Verify the scaffold repositories are valid UTF-8 and summarise them."""
import pathlib

base = pathlib.Path('/mnt/e/新建文件夹 (2)/device-repos')
for repo in ('UniXNU-chenfeng27', 'UniXNU-chenfeng27-probe'):
    root = base / repo
    print(f'== {repo} ==')
    for p in sorted(root.rglob('*')):
        if '.git' in p.parts or not p.is_file():
            continue
        raw = p.read_bytes()
        try:
            text = raw.decode('utf-8')
            bad = text.count('\ufffd')
            print(f'  {str(p.relative_to(root)):<28} {len(raw):>6} bytes  utf8 ok  lines={len(text.splitlines())}')
        except UnicodeDecodeError as exc:
            print(f'  {str(p.relative_to(root)):<28} {len(raw):>6} bytes  UTF8 ERROR: {exc}')
