#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -f "$tmp/test"; rmdir "$tmp"' EXIT
g++ -std=c++17 -Wall -Wextra -Werror -Wno-unused-function -fsanitize=undefined -fno-sanitize-recover=all test_mr2_window.cpp -o "$tmp/test"
python3 -B - <<'PY' | "$tmp/test"
from check_mr2 import MR, reconcile, span
capture = reconcile((MR/'photo.txt').read_text(encoding='utf-8'))
for r in sorted(capture['rows'], key=span):
    idx = int(r['id'])
    # Omit mixed rows, overlapping pools and Demura (not required in this scenario).
    if idx > 12 and idx != 14:
        continue
    mask = int(r['mask'], 16)
    if r['runtime'] or mask & (mask-1) or r['covered_bytes'] != (r['bytes'] if mask else 0):
        raise ValueError(r)
    print(idx, *span(r), mask.bit_length()-1 if mask else 99)
PY
sha256sum ../chenfeng-handoff/DarwinBootPkg/Driver/{DarwinBoot.c,MemoryWindow.h}
