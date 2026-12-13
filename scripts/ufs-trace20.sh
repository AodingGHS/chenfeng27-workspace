#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-trace20.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-t20"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

pairs = [
    ('  gHost.smmu = gHost.smmuMap->getVirtualAddress ();',
     '  gHost.smmu = gHost.smmuMap->getVirtualAddress ();\n  hostTrace (20, "smmu virtual address");'),
    ('  uint32_t idr1 = gSmmuIdr1;',
     '  hostTrace (21, "before context bank computation");\n  uint32_t idr1 = gSmmuIdr1;'),
    ('    uint64_t limit = wide ? ~0ULL : 0x100000000ULL;',
     '    hostTrace (22, "before DMA limit");\n    uint64_t limit = wide ? ~0ULL : 0x100000000ULL;'),
    ('  hostTrace (8, "before hostSlotsUpgrade");',
     '  hostTrace (23, "before slot upgrade marker");\n  hostTrace (8, "before hostSlotsUpgrade");'),
]
for old, new in pairs:
    assert old in t, old[:50]
    t = t.replace(old, new, 1)
p.write_text(t)
print('added traces 20/21/22/23')
PY
grep -n 'hostTrace (2[0-3]' "$F" | head -5
echo "UFS_TRACE20_DONE"
