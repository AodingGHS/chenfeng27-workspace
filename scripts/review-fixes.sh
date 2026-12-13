#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/review-fixes.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-reviewfix"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
fixes = 0

# BUG 1/2: the diagnostics block dereferences gHost.cb / gHost.smmu unguarded.
pairs = [
    ('    gRootDiagnostic.fsrBefore = read32 (gHost.cb, 0x58);',
     '    gRootDiagnostic.fsrBefore = gHost.cb ? read32 (gHost.cb, 0x58) : 0;'),
    ('    gRootDiagnostic.cba2r = read32 (gHost.smmu, 0x1800 + 4 * (report[0] >> 16));',
     '    gRootDiagnostic.cba2r = gHost.smmu ? read32 (gHost.smmu, 0x1800 + 4 * (report[0] >> 16)) : 0;'),
]
for old, new in pairs:
    if old in t:
        t = t.replace(old, new, 1)
        fixes += 1

# CLEANUP: hostReachable already returned on !gHost.smmu, so the ternary is dead weight.
old = '''  if (!gHost.smmu) return false;
  const uint32_t idr2 = gHost.smmu ? read32 (gHost.smmu, 0x28) : 0;'''
new = '''  if (!gHost.smmu) return false;
  const uint32_t idr2 = read32 (gHost.smmu, 0x28);'''
if old in t:
    t = t.replace(old, new, 1)
    fixes += 1
p.write_text(t)
print('fixes applied:', fixes)
PY
echo "=== remaining unguarded smmu/cb dereferences ==="
grep -n 'read32 (gHost.smmu\|read32 (gHost.cb' "$F" | grep -v 'gHost.smmu ?\|gHost.cb ?' | head -6
echo "REVIEW_FIXES_DONE"
