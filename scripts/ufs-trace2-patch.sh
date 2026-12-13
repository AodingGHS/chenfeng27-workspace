#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-trace2-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/chenfeng-local/drivers/NativeUfs"
cp -f "$D/NativeUfs.cpp" "$W/build-logs/NativeUfs.cpp.before-trace2"
python3 - "$D/NativeUfs.cpp" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# trace 0: right after the controller mapping succeeded
old0 = '''  if (gRootDiagnosticEnabled) {
    gRootDiagnostic.cap = read32 (gHost.hc, 0x00);'''
new0 = '''  hostTrace (0, "controller mapped");
  if (gRootDiagnosticEnabled) {
    gRootDiagnostic.cap = read32 (gHost.hc, 0x00);'''
assert old0 in t, 'trace0 anchor'
t = t.replace(old0, new0, 1)

# trace 1: after the DMA buffer is in place (before the slot geometry)
old1 = '''  const unsigned regionSlots = gHost.dmaBytes == kDmaBytes ? slots :'''
new1 = '''  hostTrace (1, "DMA buffer allocated");
  const unsigned regionSlots = gHost.dmaBytes == kDmaBytes ? slots :'''
assert old1 in t, 'trace1 anchor'
t = t.replace(old1, new1, 1)
p.write_text(t)
print('added trace 0 (after map) and 1 (after DMA)')
PY
grep -n 'hostTrace (' "$D/NativeUfs.cpp" | head -8
echo "UFS_TRACE2_PATCH_DONE"
