#!/usr/bin/env bash
set -eu
W="/mnt/e/新建文件夹 (2)"
OUT="$W/device-repos"
for d in UniXNU-chenfeng27 UniXNU-chenfeng27-probe; do
  python3 - "$OUT/$d/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if '[components]' in t:
    print('already has [components]', p); raise SystemExit(0)
# The device include array replaces the inherited one; keep only what a kernel-only
# diagnostic build needs (no GPU, no display, no storage driver yet).
t = t.replace('\n["userdata"]', '''
[components]
include = ["ArmDTPlatform", "ArmCpu"]

["userdata"]''', 1)
p.write_text(t)
print('components added', p)
PY
done
echo "COMPONENTS_PATCH_DONE"
