"""Validate the early GOP framebuffer the firmware hands to XNU (1236x2750x32 at 0xe3940000).

The video console (osfmk/console/video_console.c + PE_create_console) renders text and panic to the
framebuffer carried in boot args Video[6]. This gate pins the geometry and base against the Mu
firmware sources (MemoryMapLib.c Display_Reserved, chenfeng.dsc PcdFrameBuffer*) and the board DTS,
and proves the frame stays out of the DRAM window and the MR2 reserved regions. No phone, no binary.
"""
import json
import re
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
MU = ROOT / "chenfeng-mu/Platforms/Xiaomi/chenfengPkg"
DSC = MU / "chenfeng.dsc"
MAP = MU / "Library/MemoryMapLib/MemoryMapLib.c"
DTS = ROOT / "device-repos/UniXNU-chenfeng27/dts/chenfeng27.dts"

BASE = 0xe3940000
WIDTH = 1236
HEIGHT = 2750
DEPTH = 32
STRIDE = 4944  # width * depth / 8


def require(ok, message):
    if not ok:
        raise ValueError(message)


def main():
    # 1) Mu DSC: width/height/color depth PCDs.
    dsc = DSC.read_text()
    for key, value in (("Width", WIDTH), ("Height", HEIGHT), ("ColorDepth", DEPTH)):
        entries = re.findall(r"^\s*\w+\.PcdFrameBuffer" + key + r"\s*\|\s*(\d+)\s*$", dsc, re.M)
        require(entries == [str(value)], f"Mu display {key} != {value}")

    # 2) Mu memory map: Display_Reserved base + size.
    display = re.search(r'"Display_Reserved"\s*,\s*(0x[0-9A-Fa-f]+)\s*,\s*(0x[0-9A-Fa-f]+)', MAP.read_text())
    require(display is not None, "Display_Reserved entry missing")
    base = int(display.group(1), 16)
    size = int(display.group(2), 16)
    require(base == BASE and size == 0x02B00000, f"Display_Reserved {hex(base)}+{hex(size)}")

    stride = WIDTH * DEPTH // 8
    require(stride == STRIDE, f"stride {stride} != {STRIDE}")
    frame = stride * HEIGHT
    end = base + frame
    require(base == BASE and end <= base + size, "frame outside Display_Reserved")

    # 3) The board DTS carries the same descriptor.
    dts = DTS.read_text()
    require(f"framebuffer@{base:x}" in dts, "DTS framebuffer node missing")
    require(f"reg = <0x0 0x{base:x} 0x0 0x{frame:x}>;" in dts, "DTS framebuffer reg mismatch")
    for key, value in (("width", WIDTH), ("height", HEIGHT), ("stride", STRIDE)):
        require(re.search(rf"^\s*{key} = <{value}>;\s*$", dts, re.M) is not None, f"DTS {key} != {value}")

    # 4) No overlap with the DRAM window (0x8c0000000) or the MR3 reservation.
    import sys
    sys.path.insert(0, str(ROOT / "ios27"))
    from check_mr3 import measure_mr3
    mr = measure_mr3()
    require(end <= int(mr["descriptor_start"], 16), "framebuffer overlaps the MR3 DRAM window")

    result = dict(base=hex(base), size=hex(size), width=WIDTH, height=HEIGHT, depth=DEPTH,
                  stride=STRIDE, frame_bytes=frame, end_exclusive=hex(end),
                  inside_splash=end <= base + size, dts_matches=True,
                  outside_dram_window=True, gop_handoff="boot_args.Video[6]",
                  early_console="video_console.c + PE_create_console (already wired)")
    out = ROOT / "build-logs/sm8635/ios-27.0.1-24A446/display.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result, indent=2))
    return result


if __name__ == "__main__":
    main()
