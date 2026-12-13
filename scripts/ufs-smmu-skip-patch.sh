#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-smmu-skip-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
DST="$HOME/chenfeng-local/drivers/NativeUfs"
echo "=== restore the patched driver (dma=1 etc.) ==="
rm -rf "$DST"
cp -a /tmp/NativeUfs-patched "$DST"
grep -c 'hostTrace' "$DST/NativeUfs.cpp"
echo
echo "=== add native-ufs-smmu-skip: leave the firmware's SMMU state untouched ==="
python3 - "$DST/NativeUfs.cpp" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

old = '''  unsigned lowDma = 0;'''
new = '''  unsigned smmuSkip = 0;
  PE_parse_boot_argn ("native-ufs-smmu-skip", &smmuSkip, sizeof (smmuSkip));
  unsigned lowDma = 0;'''
assert old in t, 'lowDma anchor'
t = t.replace(old, new, 1)

old2 = '''  hostTrace (4, "before smmuBypassStream");
  if (!gSmmuLate) {
    smmuBypassStream (0x60, gHost.smmuMap, report, gHost.phys, gHost.dmaBytes);
    gHost.smmu = gHost.smmuMap->getVirtualAddress ();
  }'''
new2 = '''  hostTrace (4, "before smmuBypassStream");
  if (!smmuSkip) {
    if (!gSmmuLate) {
      smmuBypassStream (0x60, gHost.smmuMap, report, gHost.phys, gHost.dmaBytes);
      gHost.smmu = gHost.smmuMap->getVirtualAddress ();
    }
  }'''
assert old2 in t, 'smmu call'
t = t.replace(old2, new2, 1)
p.write_text(t)
print('native-ufs-smmu-skip=1 added')
PY
grep -n 'native-ufs-smmu-skip\|smmuSkip' "$DST/NativeUfs.cpp" | head -4
echo "UFS_SMMU_SKIP_DONE"
