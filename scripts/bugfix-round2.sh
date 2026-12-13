#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bugfix-round2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-round2"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
applied = []

# F1: hostReachable must not reject every buffer once the SMMU is skipped.
old = '''static bool hostReachable (uint64_t phys, uint64_t bytes, bool wide)
{'''
new = '''static unsigned gSmmuSkipped = 0;   // native-ufs-smmu-skip: the firmware mapping is kept as is

static bool hostReachable (uint64_t phys, uint64_t bytes, bool wide)
{'''
assert old in t; t = t.replace(old, new, 1); applied.append('F1-decl')

old = '''  if (!gHost.smmu) return false;'''
new = '''  if (!gHost.smmu) return gSmmuSkipped != 0;   // skipping the SMMU keeps the firmware's reachability'''
assert old in t; t = t.replace(old, new, 1); applied.append('F1-body')

# F1b: parse the switch before the DMA allocation, so hostReachable sees it.
old = '''  gRootDiagnostic.stage = "controller map";'''
new = '''  PE_parse_boot_argn ("native-ufs-smmu-skip", &gSmmuSkipped, sizeof (gSmmuSkipped));
  gRootDiagnostic.stage = "controller map";'''
assert old in t; t = t.replace(old, new, 1); applied.append('F1-hoist')

old = '''  unsigned smmuSkip = 0;
  PE_parse_boot_argn ("native-ufs-smmu-skip", &smmuSkip, sizeof (smmuSkip));
  if (!smmuSkip) {'''
new = '''  if (!gSmmuSkipped) {'''
assert old in t; t = t.replace(old, new, 1); applied.append('F1-use')

# F2: the interrupt test must use the driver's own slot geometry, not raw offsets.
old = '''      const uint64_t list = gUtrlPhys ? gUtrlPhys : gHost.phys;
      hostEnableInterrupt ();
      uint8_t *utrd = reinterpret_cast<uint8_t *> (gHost.virt);
      uint8_t *ucd = utrd + kUcdOffset;
      const uint64_t ucdPhys = list + kUcdOffset;'''
new = '''      const UfsSlot slot = ufsSlot (0);
      hostEnableInterrupt ();
      uint8_t *utrd = slot.utrd;
      uint8_t *ucd = slot.ucd;
      const uint64_t ucdPhys = slot.ucdPhys;'''
assert old in t; t = t.replace(old, new, 1); applied.append('F2-slot')

old = '''      *reinterpret_cast<uint32_t *> (utrd + 24) = (512U >> 2) | ((kRspOffset >> 2) << 16);
      *reinterpret_cast<uint32_t *> (utrd + 28) = (kPrdtOffset >> 2) << 16;'''
new = '''      *reinterpret_cast<uint32_t *> (utrd + 24) = (512U >> 2) | ((kRspOffset >> 2) << 16);
      *reinterpret_cast<uint32_t *> (utrd + 28) = (kPrdtOffset >> 2) << 16;   // no data phase'''
assert old in t; t = t.replace(old, new, 1); applied.append('F2-note')
p.write_text(t)
print('applied:', ', '.join(applied))
PY
grep -n 'gSmmuSkipped' "$F" | head -6
echo "BUGFIX_ROUND2_DONE"
