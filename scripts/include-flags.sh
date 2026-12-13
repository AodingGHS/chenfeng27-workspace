#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/include-flags.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

python3 - <<'EOF'
import json, pathlib
p = pathlib.Path.home() / "UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/iokit/DEVELOPMENT/IOPlatformExpert.cpo.json"
r = json.loads(p.read_text().strip().rstrip(","))
a = r["arguments"]
print("total args", len(a))
inc = [x for x in a if x.startswith("-I") or x in ("-isystem", "-include", "-imacros")]
print("include-ish count", len(inc))
for x in inc[:40]:
    print("  ", x[:140])
print()
print("dash-only flags:", " ".join(sorted({x for x in a if x.startswith("-") and not x.startswith("-I") and not x.startswith("-D") and not x.startswith("-U")}))[:800])
EOF
echo "INCLUDE_FLAGS_DONE"
