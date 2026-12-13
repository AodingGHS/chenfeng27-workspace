#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-idr-cache.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-idr"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# cache every SMMU identification register while it is still untouched
old = 'static uint32_t gSmmuIdr2 = 0;   // read before the stream is reprogrammed; later reads can stall'
new = ('static uint32_t gSmmuIdr0 = 0, gSmmuIdr1 = 0, gSmmuIdr2 = 0;\n'
       '// chenfeng: read while the SMMU is still untouched; reads of this block stall after the\n'
       '// stream and context bank have been reprogrammed.')
assert old in t
t = t.replace(old, new, 1)

old = '  if (!gSmmuIdr2) gSmmuIdr2 = read32 (smmu, 0x28);'
new = ('  if (!gSmmuIdr0) gSmmuIdr0 = read32 (smmu, 0x20);\n'
       '  if (!gSmmuIdr1) gSmmuIdr1 = read32 (smmu, 0x24);\n'
       '  if (!gSmmuIdr2) gSmmuIdr2 = read32 (smmu, 0x28);')
assert old in t
t = t.replace(old, new, 1)

# the post-takeover read of IDR1 becomes the cached value
old = '  uint32_t idr1 = read32 (gHost.smmu, 0x24);'
new = '  uint32_t idr1 = gSmmuIdr1;'
assert old in t
t = t.replace(old, new, 1)
p.write_text(t)
print('IDR0/IDR1/IDR2 cached before the takeover')
PY
grep -n 'gSmmuIdr' "$F" | head -6
echo "UFS_IDR_CACHE_DONE"
