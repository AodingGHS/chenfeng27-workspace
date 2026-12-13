#!/usr/bin/env bash
set -eu
W="/mnt/e/新建文件夹 (2)"
for d in UniXNU-chenfeng27 UniXNU-chenfeng27-probe; do
  python3 - "$W/device-repos/$d/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '"patch_series" = ["arch:patches/xnu/series", "os:patches/xnu/series", "device:patches/xnu/series"]'
new = '"patch_series" = ["arch:patches/xnu/series", "soc:patches/xnu-12377/series", "os:patches/xnu/series", "device:patches/xnu/series"]'
if new in t:
    print('already patched', p); raise SystemExit(0)
assert old in t, 'anchor missing in %s' % p
p.write_text(t.replace(old, new, 1))
print('patch_series fixed', p)
PY
done
echo "SERIES_PATCH_DONE"
