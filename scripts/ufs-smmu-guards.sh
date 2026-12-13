#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-smmu-guards.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
changed = 0

# every remaining unconditional read of the SMMU block becomes guarded
pairs = [
    ('  const uint32_t idr2 = read32 (gHost.smmu, 0x28);',
     '  const uint32_t idr2 = gHost.smmu ? read32 (gHost.smmu, 0x28) : 0;'),
    ('  uint32_t idr1 = read32 (gHost.smmu, 0x24);',
     '  uint32_t idr1 = gHost.smmu ? read32 (gHost.smmu, 0x24) : 0;'),
    ('    gRootDiagnostic.gfsrBefore = read32 (gHost.smmu, 0x48);',
     '    gRootDiagnostic.gfsrBefore = gHost.smmu ? read32 (gHost.smmu, 0x48) : 0;'),
    ('    gRootDiagnostic.smmuId2 = read32 (gHost.smmu, 0x28);',
     '    gRootDiagnostic.smmuId2 = gHost.smmu ? read32 (gHost.smmu, 0x28) : 0;'),
]
for old, new in pairs:
    if old in t:
        t = t.replace(old, new, 1)
        changed += 1

# the context-bank pointer must not be dereferenced when the SMMU was skipped
old = '  gHost.cb = gHost.smmu + ((1U << (((idr1 >> 28) & 7) + 1)) + (report[0] >> 16)) * 4096;'
new = '  gHost.cb = gHost.smmu ? gHost.smmu + ((1U << (((idr1 >> 28) & 7) + 1)) + (report[0] >> 16)) * 4096 : 0;'
if old in t:
    t = t.replace(old, new, 1)
    changed += 1
p.write_text(t)
print('guards added:', changed)
PY
grep -n 'gHost.smmu ?' "$F" | head -8
echo "UFS_SMMU_GUARDS_DONE"
