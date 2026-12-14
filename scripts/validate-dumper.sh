#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/validate-dumper.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"

echo "=== local legacy kernel.macho files ==="
for p in build-logs/run/kernel.macho out/kernel.macho; do
  if [ -f "$p" ]; then echo "$p  $(stat -c%s "$p") bytes"; fi
done

echo
echo "=== run the dumper on the legacy control (should be accepted) ==="
python3 -B ios27/dump_macho_layout.py build-logs/run/kernel.macho 2>&1 | python3 -c '
import json,sys
d=json.load(sys.stdin)
print("accepted:", d["accepted"])
print("checks:", json.dumps(d["checks"], indent=2))
print("base:", hex(d["base"]), "end:", hex(d["end"]), "span:", hex(d["span"]))
print("entry:", hex(d["entry"]) if d["entry"] else None)
print("banner:", d["banner"])
print("segments:", [(s["name"], hex(s["address"]), hex(s["size"])) for s in d["segments"]])
'
echo "exit=${PIPESTATUS[0]}"
echo
echo "=== cross-check with check_loader_header.py (existing harness) ==="
python3 -B ios27/check_loader_header.py 2>&1 | tail -3
echo "exit=${PIPESTATUS[0]}"
echo "VALIDATE_DUMPER_DONE"
