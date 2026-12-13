#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/mobile-clang24.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

python3 - <<'EOF'
import json, pathlib, subprocess, os

tree = pathlib.Path.home() / "UniXNU/out/chenfeng/tree"
cpo = tree / "build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/iokit/DEVELOPMENT/IOPlatformExpert.cpo.json"
record = json.loads(cpo.read_text().strip().rstrip(","))
args = record["arguments"]
src = tree / "drivers/GopFramebuffer/NativeMobileDisplay.cpp"
obj = "/tmp/nmd24.o"

for compiler in ("/opt/unixnu-linux/llvm/bin/clang", "/usr/bin/clang-21"):
    cmd, skip = [], False
    for a in args:
        if skip:
            skip = False; continue
        if a == record["file"]:
            cmd.append(str(src))
        elif a == "-o":
            cmd.extend(["-o", obj]); skip = True
        elif a.startswith("-fsanitize"):
            if a == "-fsanitize-ignorelist":
                skip = True
            continue
        else:
            cmd.append(a)
    cmd[0] = compiler
    print(f"===== {os.path.basename(compiler)} on NativeMobileDisplay.cpp =====", flush=True)
    p = subprocess.run(cmd, capture_output=True, text=True, cwd=str(cpo.parent))
    print("rc =", p.returncode)
    err = (p.stderr or "").strip().splitlines()
    for line in err[-8:]:
        print("   ", line[:170])
    if p.returncode == 0:
        print("OBJECT", os.path.getsize(obj), "bytes")
        break
EOF
echo "MOBILE_CLANG24_DONE"
