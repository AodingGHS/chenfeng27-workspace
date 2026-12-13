#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe17.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
K="$HOME/UniXNU/out/chenfeng/kernel"
ls -la "$K"
echo
python3 - "$K/kernel.json" <<'PY'
import json, sys, pathlib
p = pathlib.Path(sys.argv[1])
if not p.is_file():
    print("no kernel.json"); raise SystemExit
d = json.loads(p.read_text())
print("top-level keys:", list(d)[:10] if isinstance(d, dict) else type(d))
PY
echo "CRUMB_PROBE17_DONE"
