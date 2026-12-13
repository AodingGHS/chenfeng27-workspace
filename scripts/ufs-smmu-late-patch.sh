#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-smmu-late-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-late"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# a switch: reprogram the SMMU only after the request list is running
old = 'static uint32_t gSmmuIdr0 = 0, gSmmuIdr1 = 0, gSmmuIdr2 = 0;'
new = ('static uint32_t gSmmuIdr0 = 0, gSmmuIdr1 = 0, gSmmuIdr2 = 0;\n'
       'static uint32_t gSmmuLate = 0;   // native-ufs-smmu-late: program the stream after the queue starts')
assert old in t
t = t.replace(old, new, 1)

# parse it at the top of hostBringUp
old = '''  gRootDiagnostic.stage = "controller map";'''
new = '''  PE_parse_boot_argn ("native-ufs-smmu-late", &gSmmuLate, sizeof (gSmmuLate));
  gRootDiagnostic.stage = "controller map";'''
assert old in t
t = t.replace(old, new, 1)

# skip the early call when the late mode is on
old = '''  hostTrace (4, "before smmuBypassStream");
  smmuBypassStream (0x60, gHost.smmuMap, report, gHost.phys, gHost.dmaBytes);
  hostTrace (5, "after smmuBypassStream");
  gHost.smmu = gHost.smmuMap->getVirtualAddress ();'''
new = '''  hostTrace (4, "before smmuBypassStream");
  if (!gSmmuLate) {
    smmuBypassStream (0x60, gHost.smmuMap, report, gHost.phys, gHost.dmaBytes);
    gHost.smmu = gHost.smmuMap->getVirtualAddress ();
  }
  hostTrace (5, "after smmuBypassStream");'''
assert old in t
t = t.replace(old, new, 1)

# and do it right after the queue is running, before any command
old = '''  hostTrace (10, "after hostStartQueue");'''
new = '''  hostTrace (10, "after hostStartQueue");
  if (gSmmuLate) {
    hostTrace (13, "late SMMU programming");
    smmuBypassStream (0x60, gHost.smmuMap, report, gHost.phys, gHost.dmaBytes);
    gHost.smmu = gHost.smmuMap->getVirtualAddress ();
    hostTrace (14, "late SMMU done");
  }'''
assert old in t
t = t.replace(old, new, 1)
p.write_text(t)
print('native-ufs-smmu-late=1 added (traces 13/14 around the late call)')
PY
grep -n 'gSmmuLate' "$F" | head -8
echo "UFS_SMMU_LATE_PATCH_DONE"
