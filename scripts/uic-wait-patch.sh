#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/uic-wait-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
C="$HOME/chenfeng-local/drivers/NativeUfs/CompletionWait.h"
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$C" "$W/build-logs/CompletionWait.h.before-uic"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-uic"

python3 - "$C" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = 'static constexpr uint32_t kUfsWaitPaced = 0, kUfsWaitSpin = 1, kUfsWaitSleep = 2;'
new = ('static constexpr uint32_t kUfsWaitPaced = 0, kUfsWaitSpin = 1, kUfsWaitSleep = 2;\n'
       '// chenfeng: mode 3 never sleeps. Threads here run with cpus=1 and no IPI path, where a timed\n'
       '// thread_block is not dependable; a pure IODelay poll keeps the wait bounded and observable.\n'
       'static constexpr uint32_t kUfsWaitPoll = 3;')
assert old in t; t = t.replace(old, new, 1)
old = '  if (!interruptMode || !canBlock) return UfsWaitStep::Pause;'
new = ('  if (mode == kUfsWaitPoll) return UfsWaitStep::Pause;\n'
       '  if (!interruptMode || !canBlock) return UfsWaitStep::Pause;')
assert old in t; t = t.replace(old, new, 1)
p.write_text(t)
print('CompletionWait.h: added native-ufs-wait=3 (poll only, never sleeps)')
PY

python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
# DME_GET/SET through the UIC registers, for attribute verification and device wake-up.
helper = '''// UIC DME_GET / DME_SET through the command registers (UFSHCI 5.6): no UTP, so this works while
// the transfer path is stuck. Returns the result code (0 = success); the value is in *value.
static uint32_t hostDme (uint32_t opcode, uint32_t attribute, uint32_t selector, uint32_t setValue, uint32_t *value)
{
  if (!hostWaitRegister (0x30, 1U << 3, 1U << 3)) return 0xffffU;   // UCRDY
  hostWrite (0x20, 1U << 10);                                      // clear a stale UIC completion
  hostWrite (0x94, (attribute << 16) | (selector & 0xffff));
  hostWrite (0x98, 0);
  hostWrite (0x9c, opcode == 0x02 ? setValue : 0);
  hostWrite (0x90, opcode);                                        // 0x01 GET, 0x02 SET
  if (!hostWaitRegister (0x20, 1U << 10, 1U << 10)) return 0xfffeU;
  const uint32_t code = read32 (gHost.hc, 0x98) & 0xffU;
  if (value) *value = read32 (gHost.hc, 0x9c);
  hostWrite (0x20, 1U << 10);
  return code;
}

'''
anchor = 'static bool hostBringUp (const char **why)\n{'
assert anchor in t
t = t.replace(anchor, helper + anchor, 1)

old = '''  hostSlotsUpgrade (regionSlots, entries, wide);
  if (!hostStartQueue (why)) return false;'''
new = '''  hostSlotsUpgrade (regionSlots, entries, wide);
  if (!hostStartQueue (why)) return false;
  {
    unsigned uic = 0;
    PE_parse_boot_argn ("native-ufs-uic", &uic, sizeof (uic));
    if (uic) {
      uint32_t value = 0, code = 0;
      // 1: try to bring the link to a fast mode; 2: read a few known attributes for cross-checking.
      const uint32_t setCode = hostDme (0x02, 0x1560, 0, uic == 1 ? 0x11U : 0x10U, &value);
      const uint32_t txGear = hostDme (0x01, 0x1563, 0, 0, &value);
      const uint32_t txGearValue = value;
      const uint32_t rxGear = hostDme (0x01, 0x1564, 0, 0, &value);
      const uint32_t rxGearValue = value;
      const uint32_t pwr = hostDme (0x01, 0x1560, 0, 0, &value);
      const uint32_t pwrValue = value;
      (void) code;
      panic ("NATIVE_UFS uic: setcode=%x txgear=%x/%x rxgear=%x/%x pwr=%x/%x hc is=%08x hcs=%08x",
             setCode, txGear, txGearValue, rxGear, rxGearValue, pwr, pwrValue,
             read32 (gHost.hc, 0x20), read32 (gHost.hc, 0x30));
    }
  }'''
assert old in t; t = t.replace(old, new, 1)
p.write_text(t)
print('NativeUfs.cpp: added native-ufs-uic=1|2 (DME_SET PA_PWRMODE + attribute cross-check)')
PY
grep -n 'kUfsWaitPoll\|native-ufs-uic\|hostDme' "$C" "$F" | head -8
echo "UIC_WAIT_PATCH_DONE"
