#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/memory-authoritative.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"

echo "=== measure_mr3() authoritative ==="
python3 -B -c "import sys; sys.path.insert(0,'ios27'); from check_mr3 import measure_mr3; import json; print(json.dumps(measure_mr3(), indent=2))" 2>&1 | head -50
echo
echo "=== MR2 result.json: full rows + summary ==="
python3 -B -c "
import json
d = json.load(open('build-logs/sm8635/mr2/result.json'))
print('keys:', list(d.keys()))
print('summary:', json.dumps(d.get('summary', d), indent=2)[:1500])
print('rows:', len(d.get('rows', [])))
for r in d.get('rows', []):
    print(f\"  {r['id']} {r['label']:<10} {r['start']} .. {r['end_exclusive']}  {r['bytes']} bytes  type7={r['type7_bytes']} mode={r.get('mode','')}\")
" 2>&1 | head -40
echo "MEMORY_AUTHORITATIVE_DONE"
