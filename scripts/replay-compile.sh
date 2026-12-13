#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/replay-compile.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

T="$HOME/UniXNU/out/chenfeng/tree"
python3 - "$T" <<'PYEOF'
import json, pathlib, shlex, subprocess, sys, os

tree = pathlib.Path(sys.argv[1])
record = json.loads((tree / "build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/iokit/DEVELOPMENT/IOPlatformExpert.cpo.json").read_text().strip().rstrip(","))
args = record["arguments"]
src = tree / "drivers/NativeMobileDisplay/NativeLegacyDisplay.cpp"
cmd = []
skip_next = False
for i, a in enumerate(args):
    if skip_next:
        skip_next = False
        continue
    if a == record["file"]:
        cmd.append(str(src))
    elif a == "-o":
        cmd.append("-o")
        cmd.append("/tmp/nld.o")
        skip_next = True
    elif a.startswith("-fsanitize"):
        continue
    elif a == "-fsanitize-ignorelist" or a.startswith("-fsanitize-ignorelist="):
        skip_next = True
        continue
    else:
        cmd.append(a)
cmd += ["-I", str(tree / ".cache/xnu-work/osfmk")]
print("source:", src, "exists:", src.is_file())
print("command head:", " ".join(cmd[:6]), "... total", len(cmd))
for compiler in ("/opt/unixnu-linux/llvm/bin/clang", "/usr/bin/clang-21"):
    trial = [compiler] + cmd[1:]
    print(f"\n===== compiling with {compiler} =====", flush=True)
    p = subprocess.run(trial, capture_output=True, text=True)
    print("rc =", p.returncode)
    tail = (p.stderr or "").strip().splitlines()
    for line in tail[-25:]:
        print("   ", line)
    if p.returncode == 0:
        print("OBJECT OK:", os.path.getsize("/tmp/nld.o"), "bytes")
        break
PYEOF
echo "REPLAY_COMPILE_DONE"
