"""Verify the loader's PlaceImage layout and the boot-args quaternion against the real kernel layout.

This is the metadata complement to check_loader_header.py (which runs the compiled DarwinBoot
parser on a binary). It re-implements the deterministic PlaceImage conditions from DarwinBoot.c and
LoaderInputs.h on the layout that CI dumped from the produced kernel.macho, so the loader contract
is checked without uploading the binary.

quaternion: physBase, memSize, memSizeActual, topOfKernelData (arm_vm_init.c reads args-><name>).
"""
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_mr3 import measure_mr3

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "build-logs/sm8635/ios-27.0.1-24A446"
BLOCK = 2 << 20
SIZE_2MB = 2 << 20


def require(ok, message):
    if not ok:
        raise ValueError(message)


def main():
    layout = json.loads((DEST / "kernel-macho-layout.json").read_text())
    mr = measure_mr3()
    base, end, entry, span = layout["base"], layout["end"], layout["entry"], layout["span"]
    window = mr["window_bytes"]
    descriptor_start = int(mr["descriptor_start"], 16)
    descriptor_end = int(mr["descriptor_end_exclusive"], 16)

    require(layout["header"]["filetype"] == 12, "root image is not MH_FILESET")
    require(layout["member"]["entries_match"], "com.apple.kernel member entry != root entry")
    require(layout["member"]["checks"]["entry_executable"], "member entry not in an executable segment")

    offset = base % BLOCK
    pa = descriptor_start + offset
    require(pa + window <= descriptor_end, "physical window exceeds the descriptor")
    require(base <= entry < end, "entry outside the kernel VA range")
    require((end - base) <= window - SIZE_2MB, "kernel span exceeds the window")
    require(base & 0xFFF == 0, "kernel VA base is not 4 KiB aligned")

    # The 8 GiB window [pa, pa+window) is reservation-free: the first Android reservation sits at
    # 0xaeef00000, beyond the window end (pa+window = 0xac0004000).
    first_res = int(mr["first_android_reservation"], 16)
    require(first_res >= pa + window, "an Android reservation falls inside the window")

    quaternion = {
        "physBase": pa,
        "memSize": window,
        "memSizeActual": window,  # no reservations inside the window
        "topOfKernelData": pa + (end - base),
    }
    dram_base = 0x8C0000000
    dram_size = 0x200000000  # 8 GiB
    dram_end = dram_base + dram_size
    require(dram_base <= quaternion["physBase"] < dram_end,
            "physBase outside the ADT dram range")
    require(quaternion["topOfKernelData"] <= dram_end,
            "topOfKernelData exceeds the ADT dram range")
    require(quaternion["memSize"] == dram_size, "memSize != ADT dram-size")
    # XNU manages [physBase, physBase + memSize) (arm_vm_init.c), so the whole span must stay
    # inside the DRAM range declared by /chosen/dram-base + /chosen/dram-size.
    require(quaternion["memSize"] <= dram_end - quaternion["physBase"],
            "physBase + memSize exceeds the ADT dram range")
    require(quaternion["memSizeActual"] <= dram_end - quaternion["physBase"],
            "physBase + memSizeActual exceeds the ADT dram range")

    result = dict(
        kernel_sha256=layout["sha256"], bytes=layout["bytes"],
        root_base=hex(base), root_end=hex(end), span=hex(span), entry=hex(entry),
        offset=hex(offset), physical_base=hex(pa),
        descriptor=[mr["descriptor_start"], mr["descriptor_end_exclusive"]],
        window_bytes=window, first_reservation=hex(first_res),
        quaternion={k: hex(v) for k, v in quaternion.items()},
        adt_dram_base=hex(dram_base), adt_dram_size=hex(dram_size),
        quaternion_consistent=True, loader_layout_accepted=True,
    )
    out = DEST / "loader-layout.json"
    out.write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result, indent=2))
    return result


if __name__ == "__main__":
    main()
