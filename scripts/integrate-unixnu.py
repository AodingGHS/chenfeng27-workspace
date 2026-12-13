#!/usr/bin/env python3
"""Add the UniXNU firmware integration to chenfengPkg (per unixnu.com/zh/porting/uefi-firmware).

Idempotent: re-running is a no-op. Run inside the Mu-Silicium checkout:
    python3 integrate-unixnu.py <repo> <unixnu-repo>
"""
import os
import sys

COMPONENTS = """  #
  # UniXNU boot manager (unixnu.com/zh/porting/uefi-firmware#required-integration)
  #
  UniXNUPkg/Application/UniXNU/UniXNU.inf
  UniXNUPkg/Driver/UniXNUDxe/UniXNUDxe.inf
  UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.inf
  DarwinBootPkg/Driver/DarwinBoot.inf
  MdeModulePkg/Universal/Disk/DiskIoDxe/DiskIoDxe.inf
  FatPkg/EnhancedFatDxe/Fat.inf
"""

LIBS = """  #
  # UniXNU shared libraries
  #
  HobLib|MdePkg/Library/DxeHobLib/DxeHobLib.inf
  FdtLib|MdePkg/Library/BaseFdtLib/BaseFdtLib.inf
"""

FDF_INFS = """  # UniXNU boot manager
  INF UniXNUPkg/Application/UniXNU/UniXNU.inf
  INF UniXNUPkg/Driver/UniXNUDxe/UniXNUDxe.inf
  INF UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.inf
  INF DarwinBootPkg/Driver/DarwinBoot.inf
  INF MdeModulePkg/Universal/Disk/DiskIoDxe/DiskIoDxe.inf
  INF FatPkg/EnhancedFatDxe/Fat.inf
"""

PKG_PATHS = """        # UniXNU: boot manager app/drivers (package/) and DarwinBoot (drivers/DarwinBoot)
        os.path.abspath(os.environ.get("UNIXNU_REPO", os.path.expanduser("~/UniXNU")) + "/package"),
        os.path.abspath(os.environ.get("UNIXNU_REPO", os.path.expanduser("~/UniXNU")) + "/drivers/DarwinBoot"),
"""

MARK = "UniXNUPkg/Application/UniXNU/UniXNU.inf"


def patch_dsc(path):
    with open(path, encoding="utf-8") as f:
        s = f.read()
    if MARK in s:
        print("dsc already integrated")
        return
    if "[LibraryClasses]" not in s or "[Components]" not in s:
        raise SystemExit("unexpected dsc layout")
    s = s.replace("[Components]", LIBS + "\n[Components]", 1)
    s = s.rstrip("\n") + "\n\n" + COMPONENTS
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(s)
    print("dsc patched")


def patch_fdf(path):
    with open(path, encoding="utf-8") as f:
        s = f.read()
    if "INF UniXNUPkg/Application/UniXNU/UniXNU.inf" in s:
        print("fdf already integrated")
        return
    anchor = "  !include QcomPkg/Extra.fdf.inc"
    if anchor not in s:
        raise SystemExit("fdf anchor not found")
    s = s.replace(anchor, FDF_INFS + "\n" + anchor, 1)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(s)
    print("fdf patched")


def patch_devicebuild(path):
    with open(path, encoding="utf-8") as f:
        s = f.read()
    if "UNIXNU_REPO" in s:
        print("DeviceBuild.py already integrated")
        return
    anchor = '        "Silicium-ACPI/Silicon/Qualcomm"\n'
    if anchor not in s:
        raise SystemExit("DeviceBuild.py PackagePath anchor not found")
    s = s.replace(anchor, anchor + PKG_PATHS, 1)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(s)
    print("DeviceBuild.py patched")


def main():
    repo = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.getcwd())
    pkg = os.path.join(repo, "Platforms", "Xiaomi", "chenfengPkg")
    patch_dsc(os.path.join(pkg, "chenfeng.dsc"))
    patch_fdf(os.path.join(pkg, "chenfeng.fdf"))
    patch_devicebuild(os.path.join(pkg, "DeviceBuild.py"))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
