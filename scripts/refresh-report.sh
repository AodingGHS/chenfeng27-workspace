#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/refresh-report.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTPS_PROXY="http://$GW:7890"

DEST="$W/build-logs/sm8635/ios-27.0.1-24A446/report.json"
FORK_HEAD=$(git -C "$HOME/UniXNU-fork" rev-parse HEAD)
echo "fork HEAD: $FORK_HEAD"
echo "current report.json unixnu: $(python3 -c "import json; print(json.load(open('$DEST'))['unixnu'])")"

python3 - "$DEST" "$FORK_HEAD" <<'PY'
import json, sys
path, head = sys.argv[1], sys.argv[2]
d = json.load(open(path))
old = d.get('unixnu')
d['unixnu'] = head
json.dump(d, open(path, 'w'), indent=2)
open(path, 'a').write('\n')
print(f'unixnu: {old[:12]} -> {head[:12]}')
PY
echo "REFRESH_REPORT_DONE"
