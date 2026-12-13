#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-linkup-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-linkup"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

helper = '''// One UIC command through the UFSHCI registers: wait for HCS.UCRDY, write UCMDARG1..3 and UICCMD,
// poll IS.UCCS, then read the result code (UCMDARG2[7:0]) and the value (UCMDARG3).
static int hostUic (uint32_t command, uint32_t arg1, uint32_t arg2, uint32_t arg3, uint32_t *code, uint32_t *value)
{
  *code = 0xffffU; *value = 0;
  if (!hostWaitRegister (0x30, 1U << 3, 1U << 3)) return 0;
  hostWrite (0x20, 1U << 10);
  hostWrite (0x94, arg1);
  hostWrite (0x98, arg2);
  hostWrite (0x9c, arg3);
  hostWrite (0x90, command);
  if (!hostWaitRegister (0x20, 1U << 10, 1U << 10)) return 0;
  *code = read32 (gHost.hc, 0x98) & 0xffU;
  *value = read32 (gHost.hc, 0x9c);
  hostWrite (0x20, 1U << 10);
  return 1;
}

'''
anchor = 'static bool hostBringUp (const char **why)\n{'
assert anchor in t
t = t.replace(anchor, helper + anchor, 1)

# after the queue starts: optionally bring the link up and report
old = '''  hostTrace (10, "after hostStartQueue");'''
new = '''  hostTrace (10, "after hostStartQueue");
  uint32_t linkup = 0;
  PE_parse_boot_argn ("native-ufs-linkup", &linkup, sizeof (linkup));
  uint32_t linkSummary = 0xffffffffU;
  if (linkup) {
    hostTrace (15, "before link startup");
    uint32_t code = 0xffffU, value = 0;
    const int before = hostUic (0x01, 0x1560U << 16, 0, 0, &code, &value);   // DME_GET PA_PWRMODE
    const uint32_t pwrBefore = before ? value : 0xffffffffU;
    const int started = hostUic (0x16, 0, 0, 0, &code, &value);              // DME_LINK_STARTUP
    const uint32_t startupCode = started ? code : 0xdead0001U;
    const int after = hostUic (0x01, 0x1560U << 16, 0, 0, &code, &value);
    const uint32_t pwrAfter = after ? value : 0xffffffffU;
    linkSummary = (startupCode << 16) | (after && !code ? 1U : 0U);
    if (startupCode != 0 && linkup == 1) {
      panic ("NATIVE_UFS linkup: startup refused code=%x pwr=%08x->%08x hcs=%08x is=%08x",
             startupCode, pwrBefore, pwrAfter, read32 (gHost.hc, 0x30), read32 (gHost.hc, 0x20));
    }
    if (linkup == 1) {
      panic ("NATIVE_UFS linkup: startup ok code=%x pwr=%08x->%08x hcs=%08x is=%08x",
             startupCode, pwrBefore, pwrAfter, read32 (gHost.hc, 0x30), read32 (gHost.hc, 0x20));
    }
  }'''
assert old in t
t = t.replace(old, new, 1)

# capture the NOP result so linkup=2 can report it
old = '''  hostTrace (11, "before NOP OUT");
  if (hostNop () != kIOReturnSuccess) {'''
new = '''  hostTrace (11, "before NOP OUT");
  const IOReturn nopResult = hostNop ();
  if (linkup == 2) {
    panic ("NATIVE_UFS linkup summary: nop=%x ocs=%x link=%08x is=%08x hcs=%08x db=%08x hce=%08x",
           nopResult, gRootDiagnostic.ocs, linkSummary, read32 (gHost.hc, 0x20), read32 (gHost.hc, 0x30),
           read32 (gHost.hc, 0x58), read32 (gHost.hc, 0x34));
  }
  if (nopResult != kIOReturnSuccess) {'''
assert old in t
t = t.replace(old, new, 1)
p.write_text(t)
print('hostUic + link startup added (native-ufs-linkup=1 report / =2 continue to NOP)')
PY
grep -n 'hostUic\|native-ufs-linkup\|linkup summary' "$F" | head -8
echo "UFS_LINKUP_PATCH_DONE"
