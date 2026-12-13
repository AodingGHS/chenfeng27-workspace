#!/usr/bin/env python3
"""Port UniXNU's SEC entry-argument handoff into a plain Mu-Silicium checkout.

Upstream Mu-Silicium never publishes the first-stage loader's x0 (device tree
address), so UniXNURamDiskDxe only reports "no entry argument HOB" and the FAT
payload never becomes a block device. uefi-sheng carries the missing half.

Usage: python3 add-sec-entryarg.py <mu-silicium> <uefi-sheng>
Idempotent (each edit is guarded by its own marker).
"""
import os
import shutil
import sys

MEP_HEAD = """  // Select SP_ELx: the previous stage may enter with SPSel=0, and exceptions would
  // then be taken on the stale SP_EL1 instead of the stack set up below.
  msr   SPSel, #1
  isb

  // Clean and invalidate the data caches the previous stage left dirty, before this
  // stage's first store (x0 is preserved in x20 across the call).
  mov   x20, x0
  bl    ASM_PFX (SecCleanInvalidateDataCacheAll)
  mov   x0, x20

  // Keep x0 for the platform: the address of the device tree a Linux-style boot
  // loader hands over. The slot lives in this section, which is in RAM here.
  adr   x1, ASM_PFX (gSecEntryArg0)
  str   x0, [x1]
"""

MEP_TAIL = """
  // First argument of the previous stage, written once at entry
  .align 3
  .global ASM_PFX (gSecEntryArg0)
ASM_PFX (gSecEntryArg0):
  .quad 0
"""

SEC_EXTERN = """
// First argument (x0) of the previous stage, saved by ModuleEntryPoint.S
extern UINT64  gSecEntryArg0;
"""

SEC_PUBLISH = """
  // Pass on what the previous stage handed over in x0 (the device tree address),
  // so DXE drivers (UniXNURamDiskDxe, DarwinBoot) can use it.
  {
    UINT64  EntryArg = gSecEntryArg0;

    BuildGuidDataHob (&gSiliciumEntryArgHobGuid, &EntryArg, sizeof (EntryArg));
  }
"""

DEC_LINE = ("  gSiliciumEntryArgHobGuid            = "
            "{ 0xDAEE82E6, 0x8090, 0x4E72, { 0xBF, 0xB9, 0x78, 0xC1, 0x3C, 0xD4, 0xE3, 0x59 } }\n")


def edit(path, anchor, addition, marker, label, after=True):
    with open(path, encoding="utf-8") as f:
        s = f.read()
    if marker in s:
        print(f"{label}: already applied")
        return
    if anchor not in s:
        raise SystemExit(f"{label}: anchor not found")
    if after:
        s = s.replace(anchor, anchor + addition, 1)
    else:
        s = s.replace(anchor, addition + anchor, 1)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(s)
    print(f"{label}: patched")


def main():
    repo = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.getcwd())
    sheng = sys.argv[2] if len(sys.argv) > 2 else os.path.expanduser("~/uefi-sheng")
    sec = os.path.join(repo, "Silicon", "Silicium", "SiliciumPkg", "Sec")
    mep = os.path.join(sec, "AArch64", "ModuleEntryPoint.S")
    helper = os.path.join(sec, "AArch64", "Helper.S")
    sec_c = os.path.join(sec, "Sec.c")
    sec_inf = os.path.join(sec, "Sec.inf")
    dec = os.path.join(repo, "Silicon", "Silicium", "SiliciumPkg", "SiliciumPkg.dec")

    edit(mep, "ASM_FUNC (_ModuleEntryPoint)\n", MEP_HEAD, "gSecEntryArg0", "ModuleEntryPoint.S head")
    edit(mep, "\n  // Do Infinite Spin\n  b     .\n",
         MEP_TAIL, "gSecEntryArg0:", "ModuleEntryPoint.S tail")

    src_helper = os.path.join(sheng, "Silicon", "Silicium", "SiliciumPkg", "Sec", "AArch64", "Helper.S")
    if os.path.isfile(src_helper):
        shutil.copy2(src_helper, helper)
        print("Helper.S: copied from uefi-sheng")

    edit(sec_c, '#include "Sec.h"\n', SEC_EXTERN, "extern UINT64  gSecEntryArg0", "Sec.c extern")
    edit(sec_c,
         "  // Initialize Platform HOBs\n  Status = PlatformPeim ();\n  if (EFI_ERROR (Status)) {\n    return;\n  }\n",
         SEC_PUBLISH, "BuildGuidDataHob", "Sec.c publish")
    edit(sec_inf, "[Guids]\n  gArmMpCoreInfoGuid\n",
         "  gSiliciumEntryArgHobGuid\n", "gSiliciumEntryArgHobGuid", "Sec.inf guids")
    edit(dec,
         "  gUsbControllerInitGuid              = { 0x1C0CFFCE, 0xFC8D, 0x4E44, { 0x8C, 0x78, 0x9C, 0x9E, 0x5B, 0x53, 0x0D, 0x36 } }\n",
         DEC_LINE, "gSiliciumEntryArgHobGuid", "SiliciumPkg.dec")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
