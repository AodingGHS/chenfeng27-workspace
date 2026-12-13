#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-rebuild-driver.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
SRC="$HOME/chenfeng-local/drivers/ShengUfs-src"
DST="$HOME/chenfeng-local/drivers/NativeUfs"
ls "$SRC/NativeUfs.cpp" >/dev/null 2>&1 || { echo "source clone missing"; exit 1; }
rm -rf "$DST"; mkdir -p "$DST"; cp -a "$SRC"/* "$DST"/
echo "restored from clone: $(ls "$DST" | wc -l) files"
python3 - "$DST/NativeUfs.cpp" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# 1. compatible: accept the generic name
a = '    match = text && contains (text, data->getLength (), "qcom,sm8550-ufshc");'
b = ('    match = text && (contains (text, data->getLength (), "qcom,ufshc") ||\n'
     '                        contains (text, data->getLength (), "qcom,sm8550-ufshc"));')
assert a in t; t = t.replace(a, b, 1)
a = '    match = text && contains (text, string->getLength (), "qcom,sm8550-ufshc");'
b = ('    match = text && (contains (text, string->getLength (), "qcom,ufshc") ||\n'
     '                        contains (text, string->getLength (), "qcom,sm8550-ufshc"));')
assert a in t; t = t.replace(a, b, 1)

# 2. provider: the ADT node arrives as IOPlatformDevice
a = '  if ((!probe && !rootMode) || !OSDynamicCast (IOPlatformExpertDevice, provider)) {'
b = ('  if ((!probe && !rootMode) ||\n'
     '      (!OSDynamicCast (IOPlatformExpertDevice, provider) && !OSDynamicCast (IOPlatformDevice, provider))) {')
assert a in t; t = t.replace(a, b, 1)

# 3. DMA: start from the small layout (the big contiguous request blocks before pageout runs)
a = '''  const unsigned counts[3] = { kRegionSlots, 8, 1 };
  for (unsigned attempt = 0; attempt < 3 && !gHost.virt; ++attempt) {'''
b = '''  const unsigned counts[3] = { kRegionSlots, 8, 1 };
  unsigned dmaMode = 0;
  PE_parse_boot_argn ("native-ufs-dma", &dmaMode, sizeof (dmaMode));
  const unsigned firstAttempt = dmaMode == 1 ? 2 : dmaMode == 2 ? 1 : 0;
  for (unsigned attempt = firstAttempt; attempt < 3 && !gHost.virt; ++attempt) {'''
assert a in t; t = t.replace(a, b, 1)

# 4. SMMU: leave the firmware's mapping alone when asked
a = '''  smmuBypassStream (0x60, gHost.smmuMap, report, gHost.phys, gHost.dmaBytes);'''
b = '''  unsigned smmuSkip = 0;
  PE_parse_boot_argn ("native-ufs-smmu-skip", &smmuSkip, sizeof (smmuSkip));
  if (!smmuSkip) {
    smmuBypassStream (0x60, gHost.smmuMap, report, gHost.phys, gHost.dmaBytes);
  }'''
assert a in t; t = t.replace(a, b, 1)

# 5. the bring-up path uses gHost.smmu afterwards; guard it when skipped
a = '  uint32_t idr1 = read32 (gHost.smmu, 0x24);'
b = '  uint32_t idr1 = gHost.smmu ? read32 (gHost.smmu, 0x24) : 0;'
assert a in t; t = t.replace(a, b, 1)
p.write_text(t)
print('patched: compatible, provider, dma-mode, smmu-skip')
PY
grep -n 'native-ufs-smmu-skip\|native-ufs-dma\|IOPlatformDevice, provider' "$DST/NativeUfs.cpp" | head -5
echo "UFS_REBUILD_DRIVER_DONE"
