#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/kernel-entry-inspect.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "== boot.h Video struct =="
python3 - "$X/osfmk/pexpert/pexpert/boot.h" <<'PYEOF'
import re, sys
src = open(sys.argv[1], encoding="utf-8", errors="replace").read()
m = re.search(r"struct\s+Video\s*\{(.*?)\}", src, re.S)
print(m.group(0) if m else "Video struct not found")
m2 = re.search(r"typedef\s+struct\s+boot_args\s*\{(.*?)\}\s*boot_args_t", src, re.S)
if m2:
    block = m2.group(1)
    print("--- boot_args fields (first 20) ---")
    for line in block.splitlines()[:30]:
        line = line.strip()
        if line and not line.startswith("//"):
            print("   ", line)
PYEOF
echo
echo "== start.s entry points =="
grep -n "ENTRY(\|^_start\|\.text" "$X/osfmk/arm64/start.s" | head -10
echo
echo "== first 40 lines of the entry label =="
python3 - "$X/osfmk/arm64/start.s" <<'PYEOF'
import sys
lines = open(sys.argv[1], encoding="utf-8", errors="replace").read().splitlines()
for i, line in enumerate(lines):
    if "ENTRY(" in line:
        print(f"--- at line {i+1} ---")
        for j in range(i, min(i + 25, len(lines))):
            print(f"{j+1}: {lines[j]}")
        break
PYEOF
echo "KERNEL_ENTRY_INSPECT_DONE"
