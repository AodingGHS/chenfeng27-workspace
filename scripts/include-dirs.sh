#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/include-dirs.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

python3 - <<'EOF'
import json, pathlib
tree = pathlib.Path.home() / "UniXNU/out/chenfeng/tree"
record = json.loads((tree / "build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/iokit/DEVELOPMENT/IOPlatformExpert.cpo.json").read_text().strip().rstrip(","))
args = record["arguments"]
dirs, i = [], 0
while i < len(args):
    if args[i] == "-I":
        dirs.append(args[i+1]); i += 2; continue
    if args[i].startswith("-I") and len(args[i]) > 2:
        dirs.append(args[i][2:]); i += 1; continue
    i += 1
print("include dirs:")
for d in dirs:
    p = pathlib.Path(d) if d.startswith("/") else tree / d
    has = (p / "meta_features.h").is_file()
    print(f"  {'OK ' if p.is_dir() else 'MISS'} {'HAS meta' if has else ''} {d}")
EOF
echo "INCLUDE_DIRS_DONE"
