#!/usr/bin/env python3
"""Create the UniXNU-chenfeng device repo from UniXNU-peridot.

peridot is Redmi Turbo 3 / POCO F6 (SM8635 "cliffs"), the same SoC as
Xiaomi Civi 4 Pro (chenfeng). SoC-level values (GIC, UFS host, timebase,
cpu topology) are reused unchanged; board strings, firmware paths, payload
volume name and the panel geometry are chenfeng's.

Usage: python3 make-device-repo.py <peridot-repo> <chenfeng-repo>
"""
import os
import pathlib
import shutil
import sys

PERIDOT = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/UniXNU-peridot"))
CHENFENG = pathlib.Path(sys.argv[2] if len(sys.argv) > 2 else os.path.expanduser("~/UniXNU-chenfeng"))

TEXT = {".toml", ".py", ".md", ".txt", ".sh", ".yml", ".yaml", ".json"}


def convert(text: str) -> str:
    text = text.replace("PERIDOT_UEFI.fd", "SILICIUM_UEFI.fd")
    text = text.replace("peridotPkg", "chenfengPkg")
    text = text.replace("PERIDOTES", "CHENFENG")
    text = text.replace("Poco F6 / Redmi Turbo 3", "Xiaomi Civi 4 Pro")
    text = text.replace("Poco F6", "Xiaomi Civi 4 Pro")
    text = text.replace("Redmi Turbo 3", "Xiaomi Civi 4 Pro")
    text = text.replace("peridot-defconfig", "chenfeng_defconfig")
    text = text.replace("peridot", "chenfeng")
    # chenfeng 的 N9 面板：1236x2750
    text = text.replace("1220", "1236").replace("2712", "2750")
    return text


def main() -> int:
    if not PERIDOT.is_dir():
        raise SystemExit(f"no peridot repo at {PERIDOT}")
    if CHENFENG.exists():
        shutil.rmtree(CHENFENG)
    (CHENFENG / "scripts").mkdir(parents=True)
    (CHENFENG / "build").mkdir(parents=True)

    # board.toml
    board = (PERIDOT / "board.toml").read_text(encoding="utf-8")
    board = convert(board)
    (CHENFENG / "board.toml").write_text(board, encoding="utf-8", newline="\n")
    print("board.toml written")

    # scripts: identity helper + ADT generator
    shutil.copy2(PERIDOT / "scripts" / "d22ap_identity.py", CHENFENG / "scripts" / "d22ap_identity.py")

    adt = (PERIDOT / "scripts" / "make-peridot-adt.py").read_text(encoding="utf-8")
    adt = convert(adt)
    adt = adt.replace("make-peridot-adt.py", "make-chenfeng-adt.py")
    # 每一处 "chenfeng" 已经是 chenfeng；把打印里的措辞也换掉
    adt = adt.replace("chenfeng ADT:", "chenfeng ADT:")
    (CHENFENG / "scripts" / "make-chenfeng-adt.py").write_text(adt, encoding="utf-8", newline="\n")
    print("make-chenfeng-adt.py written")

    # copy the remaining scripts that do not mention the board
    for name in ("build-arm-driver.py", "extract-d22ap-identity.py", "patch-xnu-entry-probe.py",
                 "xnu-panic-screen.c"):
        src = PERIDOT / "scripts" / name
        if src.is_file():
            shutil.copy2(src, CHENFENG / "scripts" / name)

    print("tree:")
    for p in sorted(CHENFENG.rglob("*")):
        if p.is_file():
            print("  ", p.relative_to(CHENFENG))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
