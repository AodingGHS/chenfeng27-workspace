#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bindings.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

R="$HOME/UniXNU/out/chenfeng/kernel/kernel.json"
python3 - "$R" <<'PYEOF'
import json, sys
d = json.load(open(sys.argv[1]))
b = d.get("bindings", {})
print("bindings type:", type(b).__name__, "count:", len(b) if hasattr(b, "__len__") else "?")
names = [k for k in (b if isinstance(b, dict) else []) if "crypto" in k.lower() or "prng" in k.lower()]
print("crypto-related bindings:", names[:20])
if names:
    for n in names[:5]:
        print(" ", n, "->", b[n])
ki = d.get("kernel_interfaces", {})
print()
print("kernel_interfaces count:", len(ki) if hasattr(ki, "__len__") else "?")
knames = [k for k in (ki if isinstance(ki, dict) else []) if "crypto" in k.lower()]
print("crypto interfaces:", knames[:10])
PYEOF
echo "BINDINGS_DONE"
