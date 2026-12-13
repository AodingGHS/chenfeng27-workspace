#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/prelink-report.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

R="$HOME/UniXNU/out/chenfeng/kernel/kernel.json"
python3 - "$R" <<'PYEOF'
import json, sys
d = json.load(open(sys.argv[1]))
print("report keys:", sorted(d.keys())[:20])
mods = d.get("module_entrypoints", {})
print("modules:", len(mods))
for name in sorted(mods):
    print("  ", name)
print()
print("roots:", d.get("roots"))
print("early_security_initializers:", d.get("early_security_initializers"))
PYEOF
echo "PRELINK_REPORT_DONE"
