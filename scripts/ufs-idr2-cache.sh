#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-idr2-cache.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-idr2"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# 1. cache IDR2 while the SMMU is still untouched, and expose it
old = '''static uintptr_t gExtraSmmu, gExtraCb;'''
new = '''static uint32_t gSmmuIdr2 = 0;   // read before the stream is reprogrammed; later reads can stall
static uintptr_t gExtraSmmu, gExtraCb;'''
assert old in t, 'extra smmu globals'
t = t.replace(old, new, 1)

old = '''  uintptr_t smmu = mapPhys (0x15000000ULL, 0xd0000, keep);
  if (!smmu) {
    panic ("NATIVE_UFS smmu: map failed");
  }'''
new = '''  uintptr_t smmu = mapPhys (0x15000000ULL, 0xd0000, keep);
  if (!smmu) {
    panic ("NATIVE_UFS smmu: map failed");
  }
  if (!gSmmuIdr2) gSmmuIdr2 = read32 (smmu, 0x28);'''
assert old in t, 'smmu map anchor'
t = t.replace(old, new, 1)

# 2. the DMA limit uses the cached value instead of reading the SMMU again
old = '''    const uint32_t idr2 = gHost.smmu ? read32 (gHost.smmu, 0x28) : 0;'''
new = '''    const uint32_t idr2 = gSmmuIdr2;'''
assert old in t, 'idr2 read'
t = t.replace(old, new, 1)
p.write_text(t)
print('IDR2 read moved in front of the stream reprogramming')
PY
grep -n 'gSmmuIdr2' "$F" | head -5
echo "UFS_IDR2_CACHE_DONE"
