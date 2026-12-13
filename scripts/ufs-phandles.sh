#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-phandles.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import json, sys
from pathlib import Path
sys.path.insert(0, '/mnt/e/新建文件夹 (2)/ios27')
from check_memory import DTBO_SHA, choose, merge
from check_sm8635 import child, dt, require, root, stock_fdt
import hashlib, struct

base, digest = stock_fdt()
data = (root/'out/dtbo_stock.img').read_bytes()
index, overlay = choose(data, tuple(dt.read_fdt(base).cells('qcom,msm-id')))
merged = merge(base, overlay)
tree = dt.read_fdt(merged)

phandles = {n.scalar('phandle'): n for n in tree.walk() if 'phandle' in n.properties}
soc = child(tree, 'soc')
ufs = child(soc, 'ufshc@1d84000')

def hexprop(node, key):
    v = node.properties.get(key)
    if v is None: return None
    return v.hex()

def cells_of(prop):
    raw = ufs.properties.get(prop, b'')
    return list(struct.unpack(f'>{len(raw)//4}I', raw)) if len(raw) % 4 == 0 else raw.hex()

print('ufshc phandles in iommus:', cells_of('iommus'))
print('ufshc phys:', cells_of('phys'))
clocks = cells_of('clocks')
print('ufshc clocks cells:', clocks)
resets = cells_of('resets')
print('ufshc resets cells:', resets)

def describe(name):
    n = phandles.get(name)
    if n is None:
        print(f'phandle 0x{name:x}: NOT FOUND'); return
    print(f'phandle 0x{name:x} -> {n.name}  compatible={n.properties.get("compatible")}')

for h in (0x129, 0x1a7, 0x16e):
    describe(h)

print()
print('=== clock controller node (0x16e) full properties ===')
cc = phandles.get(0x16e)
if cc:
    for k, v in sorted(cc.properties.items()):
        print(f'  {k}: {v.hex() if isinstance(v, bytes) else v}'[:220])
print()
print('=== ufsphy_mem@1d80000 full properties ===')
for k, v in sorted(child(soc,'ufsphy_mem@1d80000').properties.items()):
    print(f'  {k}: {v.hex() if isinstance(v, bytes) else v}'[:220])
print()
print('=== apps-smmu@15000000 full properties ===')
for k, v in sorted(child(soc,'apps-smmu@15000000').properties.items()):
    print(f'  {k}: {v.hex() if isinstance(v, bytes) else v}'[:220])
print('UFS_PHANDLES_DONE')
PY
echo "log: $LOG"
