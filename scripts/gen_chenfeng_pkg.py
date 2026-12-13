#!/usr/bin/env python3
"""Generate Platforms/Xiaomi/chenfengPkg + Resources/Configs/chenfeng.toml from the
in-tree peridotPkg (peridot = Redmi Turbo 3 / POCO F6, same SM8635 / cliffs platform).

Run inside the Mu-Silicium checkout:  python3 gen_chenfeng_pkg.py [repo_root]
Idempotent: deletes and regenerates chenfengPkg.
"""

import os
import shutil
import sys

GUID_OLD = "24A485CE-6DF5-476A-9F91-5312E0B766A1"
GUID_NEW = "BED749B0-98E3-4C99-A433-6F48ABAE70CF"  # generated for chenfeng

TEXT_EXT = {".dsc", ".fdf", ".dec", ".inc", ".inf", ".c", ".h", ".py", ".asl", ".aslc", ".txt", ".md"}

RENAME = {
    "peridot.dsc": "chenfeng.dsc",
    "peridot.fdf": "chenfeng.fdf",
    "peridot.dec": "chenfeng.dec",
}

ACPI_DSC_OLD = """[Components]
  #
  # ACPI Tables
  #
  chenfeng/AcpiTables.inf"""

ACPI_DSC_NEW = """[Components]
  #
  # ACPI Tables
  #
  # TODO: 这里是 Silicium-ACPI 子模块里的平台包。chenfeng 还没有自己的，
  # 先用 peridot 的（同为 SM8635 平台，ACPI 描述基本通用）；稳定后再从
  # Silicium-ACPI/Platforms/Xiaomi/peridot 复制一份改名。
  peridot/AcpiTables.inf"""

BINARIES_TODO = (
    "# TODO(Binaries): 下面对高通预编译 DXE 的引用全部指向 Binaries/peridot"
    "（Binaries 子模块里只有已支持机型的目录）。\n"
    "# chenfeng 要换成自己的一份时：cp -r Binaries/peridot Binaries/chenfeng，"
    "再把本文件和 RAW.inc/APRIORI.inc 里的\n"
    "# Binaries/peridot/ 改成 Binaries/chenfeng/。两边同 SoC，先跑通再分离。\n"
)


def convert(text: str) -> str:
    text = text.replace("peridotPkg", "chenfengPkg")
    text = text.replace("peridot", "chenfeng")
    text = text.replace("Poco F6", "Xiaomi Civi 4 Pro")
    text = text.replace("Poco_F6_chenfeng", "Civi_4_Pro_chenfeng")
    text = text.replace(GUID_OLD, GUID_NEW)
    # panel: 1220x2712 -> 1236x2750 (N9 panel read out of chenfeng's dtbo)
    text = text.replace("|1220", "|1236").replace("|2712", "|2750")
    # prebuilt Qualcomm DXE blobs stay on peridot for now
    text = text.replace("Binaries/chenfeng/", "Binaries/peridot/")
    text = text.replace("Binaries/chenfeng ", "Binaries/peridot ")
    return text


def main() -> int:
    repo = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.getcwd())
    src = os.path.join(repo, "Platforms", "Xiaomi", "peridotPkg")
    dst = os.path.join(repo, "Platforms", "Xiaomi", "chenfengPkg")
    cfg = os.path.join(repo, "Resources", "Configs", "chenfeng.toml")

    if not os.path.isdir(src):
        print(f"peridotPkg not found at {src}")
        return 1

    if os.path.isdir(dst):
        shutil.rmtree(dst)

    written = []
    for root, _dirs, files in os.walk(src):
        rel = os.path.relpath(root, src)
        out_dir = os.path.join(dst, rel) if rel != "." else dst
        os.makedirs(out_dir, exist_ok=True)
        for name in files:
            sp = os.path.join(root, name)
            name_out = RENAME.get(name, convert(name))
            dp = os.path.join(out_dir, name_out)
            ext = os.path.splitext(name)[1].lower()
            if ext in TEXT_EXT:
                with open(sp, "r", encoding="utf-8", errors="surrogateescape") as f:
                    body = f.read()
                body = convert(body)
                with open(dp, "w", encoding="utf-8", newline="\n") as f:
                    f.write(body)
            else:
                shutil.copy2(sp, dp)
            written.append(os.path.relpath(dp, dst))

    dsc = os.path.join(dst, "chenfeng.dsc")
    with open(dsc, encoding="utf-8") as f:
        body = f.read()
    if ACPI_DSC_OLD in body:
        body = body.replace(ACPI_DSC_OLD, ACPI_DSC_NEW)
    body = body.replace(
        "  #\n  # 0 = SM8635\n  # 1 = SM7675\n  #\n  SOC_TYPE                       = 0\n",
        "  #\n  # 0 = SM8635 (chenfeng / peridot)\n  # 1 = SM7675\n  #\n  SOC_TYPE                       = 0\n",
    )
    with open(dsc, "w", encoding="utf-8", newline="\n") as f:
        f.write(body)

    fdf = os.path.join(dst, "chenfeng.fdf")
    with open(fdf, encoding="utf-8") as f:
        body = f.read()
    body = body.replace(
        "INF RuleOverride = ACPITABLE chenfeng/AcpiTables.inf",
        "INF RuleOverride = ACPITABLE peridot/AcpiTables.inf   # TODO: 换成 chenfeng 的 ACPI 平台包",
    )
    with open(fdf, "w", encoding="utf-8", newline="\n") as f:
        f.write(body)

    dxe = os.path.join(dst, "Include", "DXE.inc")
    with open(dxe, encoding="utf-8") as f:
        body = f.read()
    if "TODO(Binaries)" not in body:
        body = BINARIES_TODO + body
    with open(dxe, "w", encoding="utf-8", newline="\n") as f:
        f.write(body)

    toml = '''#
# Device: Xiaomi Civi 4 Pro (chenfeng), SM8635 / cliffs
# 数值来源：boot.img / vendor_boot.img / dtbo.img 实测 + peridot 同平台参照
#
# Boot Shim Configs
#
[boot_shim]
requires_kernel_header = true

#
# UEFI FD Configs
# 与 peridot / aston / giulia / pong / qrd8550 相同：同平台共用一个装载地址。
# 首启纯黑屏时第一个怀疑对象。
#
[uefi_fd]
base = 0xA7100000
size = 0x300000

#
# Android Boot Image Kernel Configs
# append_dtb: 先 false —— Resources/DTBs/chenfeng.dtb 还没生成；
# XenU 的 ADT 设备树就位后再打开。
#
[boot_image_kernel]
kernel_compression = "gzip"
append_dtb         = false

#
# Android Boot Image Configs
# header v4 与 chenfeng boot.img 实测一致；os_patch_level 取 AVB 里的 2026-09-01
#
[boot_image]
header_version = 4
os_version     = "14.0.0"
os_patch_level = "2026-09"
'''
    with open(cfg, "w", encoding="utf-8", newline="\n") as f:
        f.write(toml)

    print("generated files:")
    for p in sorted(written + ["../Resources/Configs/chenfeng.toml"]):
        print("  ", p)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
