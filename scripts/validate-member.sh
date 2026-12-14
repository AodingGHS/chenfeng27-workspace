#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/validate-member.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
python3 -B ios27/dump_macho_layout.py ios27/inputs/24A446/d93ap/kernelcache.decompressed > /tmp/stock-layout.json 2>&1 || true
python3 - <<'PY'
import json
d = json.load(open('/tmp/stock-layout.json'))
print('root filetype:', d['header']['filetype'])
print('root entry:', hex(d['entry']))
print('member filetype:', d['member']['header']['filetype'])
print('member entry:', hex(d['member']['entry']))
print('entries_match:', d['member']['entries_match'])
print('member entry_executable:', d['member']['checks']['entry_executable'])
print('member accepted:', d['member']['accepted'])
PY
echo "VALIDATE_MEMBER_DONE"
