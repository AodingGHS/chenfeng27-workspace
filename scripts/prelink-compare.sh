#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/prelink-compare.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
P="$W/build-logs/ci-macos/artifacts/unixnu-chenfeng27-logs-1/prelink.log"
echo "=== record site count ==="
sed 's/\x1b\[[0-9;]*m//g' "$P" | awk -F'\t' '/^(missing|stubbed)/{c++} END{print "prelink sites:", c}'
echo
echo "=== policy site count ==="
python3 - "$W/device-repos/UniXNU-chenfeng27/package/prelink-regression.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
print('missing:', sum(len(v) for v in d['missing'].values()),
      'stubbed:', sum(len(v) for v in d['stubbed'].values()),
      'total:', sum(len(v) for v in d['missing'].values()) + sum(len(v) for v in d['stubbed'].values()))
print('pin:', d['kernelcache_sha256'][:16])
PY
echo "PRELINK_COMPARE_DONE"
