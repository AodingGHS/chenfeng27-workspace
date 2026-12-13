#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-trace8-10.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-trace8"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# 1. trace semantics: panic at the first reached point whose number is >= the requested one
old = '''  unsigned trace = 0;
  if (PE_parse_boot_argn ("native-ufs-trace", &trace, sizeof (trace)) && trace == step) {
    panic ("NATIVE_UFS trace %u: %s", step, name);
  }'''
new = '''  unsigned trace = 0;
  if (PE_parse_boot_argn ("native-ufs-trace", &trace, sizeof (trace)) && trace && step >= trace) {
    panic ("NATIVE_UFS trace %u: %s", step, name);
  }'''
assert old in t, 'trace helper'
t = t.replace(old, new, 1)

# 2. traces around slot upgrade / queue start / NOP OUT
old = '''  hostSlotsUpgrade (regionSlots, entries, wide);
  if (!hostStartQueue (why)) return false;'''
new = '''  hostTrace (8, "before hostSlotsUpgrade");
  hostSlotsUpgrade (regionSlots, entries, wide);
  hostTrace (9, "after hostSlotsUpgrade");
  if (!hostStartQueue (why)) return false;
  hostTrace (10, "after hostStartQueue");'''
assert old in t, 'slot/queue anchors'
t = t.replace(old, new, 1)

old = '''  if (hostNop () != kIOReturnSuccess) {
    gHost.ready = false;
    *why = "NOP OUT";'''
new = '''  hostTrace (11, "before NOP OUT");
  if (hostNop () != kIOReturnSuccess) {
    gHost.ready = false;
    *why = "NOP OUT";'''
assert old in t, 'nop anchor'
t = t.replace(old, new, 1)

old = '''  uint32_t power = 0;
  gRootDiagnostic.stage = "power mode query";'''
new = '''  hostTrace (12, "after NOP OUT");
  uint32_t power = 0;
  gRootDiagnostic.stage = "power mode query";'''
assert old in t, 'power anchor'
t = t.replace(old, new, 1)
p.write_text(t)
print('trace semantics changed; added 8/9/10/11/12')
PY
grep -n 'hostTrace (' "$F" | head -14
echo "UFS_TRACE8_10_DONE"
