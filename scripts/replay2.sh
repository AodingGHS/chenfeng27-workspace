#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/replay2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

python3 - <<'EOF'
import json, pathlib, subprocess, os

tree = pathlib.Path.home() / "UniXNU/out/chenfeng/tree"
record = json.loads((tree / "build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/iokit/DEVELOPMENT/IOPlatformExpert.cpo.json").read_text().strip().rstrip(","))
args = record["arguments"]

def build(src, out, compiler):
    cmd, skip = [], False
    for a in args:
        if skip:
            skip = False
            continue
        if a == record["file"]:
            cmd.append(str(src))
        elif a == "-o":
            cmd.extend(["-o", out]); skip = True
        elif a.startswith("-fsanitize"):
            if a == "-fsanitize-ignorelist":
                skip = True
            continue
        else:
            cmd.append(a)
    cmd = [compiler] + cmd[1:]
    p = subprocess.run(cmd, capture_output=True, text=True, cwd=str(tree))
    return p

tests = [
    ("symlinked dir", tree / "drivers/NativeMobileDisplay/NativeLegacyDisplay.cpp", "/opt/unixnu-linux/llvm/bin/clang"),
    ("real dir",      tree / "drivers/GopFramebuffer/NativeLegacyDisplay.cpp",     "/opt/unixnu-linux/llvm/bin/clang"),
    ("real dir c21",  tree / "drivers/GopFramebuffer/NativeLegacyDisplay.cpp",     "/usr/bin/clang-21"),
]
for label, src, compiler in tests:
    print(f"===== {label}: {src.name} with {os.path.basename(compiler)} =====", flush=True)
    p = build(src, "/tmp/nld.o", compiler)
    print("rc =", p.returncode)
    lines = (p.stderr or "").strip().splitlines()
    for line in lines[-12:]:
        print("   ", line[:160])
    if p.returncode == 0 and os.path.exists("/tmp/nld.o"):
        print("OBJECT", os.path.getsize("/tmp/nld.o"), "bytes")
EOF
echo "REPLAY2_DONE"
