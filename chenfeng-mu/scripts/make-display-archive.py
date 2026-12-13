#!/usr/bin/env python3
"""Build the display archive that the kernel link expects.

The shipped recipes for this UniXNU revision are stale: `build-arm-driver.py`
looks for `drivers/NativeMobileDisplay`, the driver now lives in
`drivers/GopFramebuffer`, and its `NativeLegacyDisplay.cpp` source still includes
`OriginalLegacyFramebufferABI.h`, which no longer exists. That legacy source also
crashes the toolchain clang in its parser, so this recipe compiles the *current*
source (`NativeMobileDisplay.cpp`) with the same compiler the XNU build used, and
writes the archive plus the `build-report.json` the build script qualifies by hash.

Run from the build tree: it is listed in the device repository's
`[kernel] archives`, so `unixnu build kernel` runs it before the link.
"""
import hashlib
import json
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
RECORD = ROOT / "build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/iokit/DEVELOPMENT/IOPlatformExpert.cpo.json"
SOURCE = ROOT / "drivers/GopFramebuffer/NativeMobileDisplay.cpp"
OUT_DIR = ROOT / "build/gop-framebuffer"
ARCHIVE = OUT_DIR / "libGopFramebuffer.late.a"
COMPILER = "/opt/unixnu-linux/llvm/bin/clang"


def main() -> int:
    if not RECORD.is_file():
        print("display archive: no compile record yet (bootstrap pass first)", file=sys.stderr)
        return 1
    if not SOURCE.is_file():
        print(f"display archive: missing {SOURCE}", file=sys.stderr)
        return 1

    record = json.loads(RECORD.read_text().strip().rstrip(","))
    args = record["arguments"]
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    obj = OUT_DIR / "NativeMobileDisplay.o"

    command, skip = [], False
    for value in args:
        if skip:
            skip = False
            continue
        if value == record["file"]:
            command.append(str(SOURCE))
        elif value == "-o":
            command.extend(["-o", str(obj)])
            skip = True
        elif value.startswith("-fsanitize"):
            if value == "-fsanitize-ignorelist":
                skip = True
            continue
        else:
            command.append(value)
    command[0] = COMPILER

    result = subprocess.run(command, capture_output=True, text=True, cwd=str(RECORD.parent))
    if result.returncode != 0:
        sys.stderr.write(result.stderr[-4000:])
        return result.returncode

    if ARCHIVE.exists():
        ARCHIVE.unlink()
    archived = subprocess.run(["llvm-ar", "rcs", str(ARCHIVE), str(obj)], capture_output=True, text=True)
    if archived.returncode != 0:
        sys.stderr.write(archived.stderr)
        return archived.returncode

    report = {
        "archive": str(ARCHIVE.relative_to(ROOT)),
        "archive_sha256": hashlib.sha256(ARCHIVE.read_bytes()).hexdigest(),
        "source_sha256": {
            "drivers/GopFramebuffer/NativeMobileDisplay.cpp": hashlib.sha256(SOURCE.read_bytes()).hexdigest(),
        },
        "compiler": COMPILER,
    }
    (OUT_DIR / "build-report.json").write_text(json.dumps(report, indent=2) + "\n")
    print(f"display archive: {ARCHIVE.stat().st_size} bytes, compiler {COMPILER}", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
