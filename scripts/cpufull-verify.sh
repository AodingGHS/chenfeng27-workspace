#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/cpufull-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
A="$W/build-logs/run/cpufull.adt"
dtc -I dtb -O dts "$A" > "$W/build-logs/run/cpufull.dts" 2>&1
echo "=== dts size: $(wc -l < "$W/build-logs/run/cpufull.dts") lines ==="
python3 - <<'PY'
import pathlib, re
text = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/run/cpufull.dts').read_text()
start = text.index('cpus {')
block = text[start:start + 2600]
print(block)
PY
echo "CPUFULL_VERIFY_DONE"
