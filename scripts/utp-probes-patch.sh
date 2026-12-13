#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/utp-probes-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-utpprobes"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-regdump' in t:
    print('already patched')
    raise SystemExit(0)

# 1) controller reset + re-init, right after the queue stop and before the normal start path.
old = '''  gRootDiagnostic.stage = "SMMU and request list";
  if (!hostStopQueue (why)) return false;'''
new = '''  gRootDiagnostic.stage = "SMMU and request list";
  if (!hostStopQueue (why)) return false;
  {
    unsigned reset = 0;
    PE_parse_boot_argn ("native-ufs-reset", &reset, sizeof (reset));
    if (reset) {
      // Full controller reset: HCE down, HCS.UFSHCR up, wait for it to clear, then re-enable.
      hostWrite (0x34, 0);
      IODelay (200);
      hostWrite (0x30, 1);
      bool cleared = false;
      for (unsigned i = 0; i < 1000; i++) {
        if ((read32 (gHost.hc, 0x30) & 1U) == 0) { cleared = true; break; }
        IODelay (100);
      }
      hostWrite (0x34, 1);
      IODelay (200);
      if (!cleared) { *why = "controller reset did not clear"; return false; }
    }
  }'''
assert old in t, 'reset anchor'
t = t.replace(old, new, 1)

# 2) probes after the queue start: register dump and PA_PWRMODE sweep (both avoid the doorbell).
old2 = '''  hostSlotsUpgrade (regionSlots, entries, wide);
  if (!hostStartQueue (why)) return false;
  {'''
new2 = '''  hostSlotsUpgrade (regionSlots, entries, wide);
  if (!hostStartQueue (why)) return false;
  {
    unsigned regdump = 0;
    PE_parse_boot_argn ("native-ufs-regdump", &regdump, sizeof (regdump));
    if (regdump) {
      panic ("NATIVE_UFS regs\\n"
             "cap=%08x ver=%08x hcs=%08x hce=%08x is=%08x ie=%08x\\n"
             "utrlba=%08x %08x utrldb=%08x utrlc=%08x utrlsr=%08x\\n"
             "utrle=%08x utrlrsr=%08x ucrdy=%08x\\n"
             "uecpa=%08x %08x utmrlba=%08x %08x utmrldb=%08x utmrlrsr=%08x\\n"
             "uiccmd=%08x uicargs1=%08x uicargs2=%08x uicargs3=%08x",
             read32 (gHost.hc, 0x00), read32 (gHost.hc, 0x08),
             read32 (gHost.hc, 0x30), read32 (gHost.hc, 0x34),
             read32 (gHost.hc, 0x20), read32 (gHost.hc, 0x24),
             read32 (gHost.hc, 0x50), read32 (gHost.hc, 0x54),
             read32 (gHost.hc, 0x58), read32 (gHost.hc, 0x5c),
             read32 (gHost.hc, 0x60),
             read32 (gHost.hc, 0x14), read32 (gHost.hc, 0x18),
             read32 (gHost.hc, 0x1c),
             read32 (gHost.hc, 0x70), read32 (gHost.hc, 0x74),
             read32 (gHost.hc, 0x80), read32 (gHost.hc, 0x84),
             read32 (gHost.hc, 0x88), read32 (gHost.hc, 0x8c),
             read32 (gHost.hc, 0x90), read32 (gHost.hc, 0x94),
             read32 (gHost.hc, 0x98), read32 (gHost.hc, 0x9c));
    }
  }
  {
    unsigned sweep = 0;
    PE_parse_boot_argn ("native-ufs-pwr-sweep", &sweep, sizeof (sweep));
    if (sweep) {
      // Which PA_PWRMODE values does this device accept?  A successful set may wake the link and
      // unblock the doorbell, so record the whole sweep in one boot.
      const uint32_t candidates[10] = { 1, 2, 3, 4, 5, 6, 7, 0x10, 0x11, 0x12 };
      uint32_t codes[10] = { 0 };
      uint32_t value = 0;
      for (unsigned i = 0; i < 10; i++) {
        codes[i] = hostDme (0x02, 0x1560, 0, candidates[i], &value);
      }
      panic ("NATIVE_UFS pwr sweep\\n"
             "set %x:%x %x:%x %x:%x %x:%x %x:%x %x:%x %x:%x %x:%x %x:%x %x:%x",
             candidates[0], codes[0], candidates[1], codes[1], candidates[2], codes[2],
             candidates[3], codes[3], candidates[4], codes[4], candidates[5], codes[5],
             candidates[6], codes[6], candidates[7], codes[7], candidates[8], codes[8],
             candidates[9], codes[9]);
    }
  }
  {'''
assert old2 in t, 'probe anchor'
t = t.replace(old2, new2, 1)
p.write_text(t)
print('probes added: reset, regdump, pwr-sweep')
PY
grep -n 'native-ufs-reset\|native-ufs-regdump\|native-ufs-pwr-sweep' "$F" | head -6
echo "UTP_PROBES_PATCH_DONE"
