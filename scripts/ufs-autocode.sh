#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-autocode.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-autocode"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

helper = '''// Auto-report: instead of halting on the panic screen, sleep a code-dependent time and reset.
// The loader has already written the fastboot BCB, so the reset lands in fastboot and the host
// can time it. Code 0 resets at once (baseline); each unit is 2000 ms.
static void probeResetNow (void)
{
  register uint64_t x0 __asm__ ("x0") = 0x84000009;   // PSCI SYSTEM_RESET
  register uint64_t x1 __asm__ ("x1") = 0;
  register uint64_t x2 __asm__ ("x2") = 0;
  register uint64_t x3 __asm__ ("x3") = 0;
  __asm__ volatile ("smc #0" : "+r" (x0) : "r" (x1), "r" (x2), "r" (x3) : "memory");
  for (;;) { __asm__ volatile ("wfe"); }
}

static unsigned gAutoCode = 0;
static bool autoMode (void)
{
  if (gAutoCode) return true;
  unsigned value = 0;
  if (PE_parse_boot_argn ("native-ufs-autocode", &value, sizeof (value)) && value) {
    gAutoCode = value;
    return true;
  }
  return false;
}

static void probeReport (unsigned code)
{
  IOSleep (uint64_t (code) * 2000ULL);
  probeResetNow ();
}

'''
anchor = 'static void hostTrace (unsigned step, const char *name)'
assert anchor in t
t = t.replace(anchor, helper + anchor, 1)

# fwfmt mode 2: report "reached the submit point"
old = '''    IOSleep (2000);
    panic ("NATIVE_UFS fwfmt 2: submitted, slept, no MMIO read (utrd0=%08x ocs=%02x)",'''
new = '''    IOSleep (2000);
    if (autoMode ()) probeReport (1);
    panic ("NATIVE_UFS fwfmt 2: submitted, slept, no MMIO read (utrd0=%08x ocs=%02x)",'''
assert old in t
t = t.replace(old, new, 1)

# fwfmt mode 3: report 2 + ocs (0..15)
old = '''    panic ("NATIVE_UFS fwfmt 3: memory-OCS poll\\n"'''
new = '''    if (autoMode ()) probeReport (2 + (*reinterpret_cast<volatile uint32_t *> (utrd + 8) & 0x0fU));
    panic ("NATIVE_UFS fwfmt 3: memory-OCS poll\\n"'''
assert old in t
t = t.replace(old, new, 1)
p.write_text(t)
print('probeReport added; fwfmt 2 -> code 1, fwfmt 3 -> code 2+ocs')
PY
grep -n 'probeReport\|autoMode' "$F" | head -6
echo "UFS_AUTOCODE_DONE"
