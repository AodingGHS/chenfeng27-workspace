#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/replay3.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

python3 - <<'EOF'
import json, pathlib, subprocess, os

tree = pathlib.Path.home() / "UniXNU/out/chenfeng/tree"
cpo = tree / "build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/iokit/DEVELOPMENT/IOPlatformExpert.cpo.json"
record = json.loads(cpo.read_text().strip().rstrip(","))
args = record["arguments"]
cwd = cpo.parent                      # the component build dir: '.' means this
src = tree / "drivers/GopFramebuffer/NativeLegacyDisplay.cpp"

def build(compiler, out):
    cmd, skip = [], False
    for a in args:
        if skip:
            skip = False; continue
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
    print(f"----- {os.path.basename(compiler)} (cwd={cwd.name}) -----", flush=True)
    p = subprocess.run(cmd, capture_output=True, text=True, cwd=str(cwd))
    print("rc =", p.returncode)
    for line in (p.stderr or "").strip().splitlines()[-15:]:
        print("   ", line[:170])
    return p.returncode == 0

if build("/opt/unixnu-linux/llvm/bin/clang", "/tmp/nld24.o"):
    print("CLANG24 OK", os.path.getsize("/tmp/nld24.o"))
elif build("/usr/bin/clang-21", "/tmp/nld21.o"):
    print("CLANG21 OK", os.path.getsize("/tmp/nld21.o"))
else:
    print("BOTH FAILED")
EOF
echo "REPLAY3_DONE"
