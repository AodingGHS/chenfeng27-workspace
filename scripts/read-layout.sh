#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/read-layout.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
python3 - <<'PY'
import json
d = json.load(open('build-logs/sm8635/ios-27.0.1-24A446/kernel-macho-layout.json'))
print('root base:', hex(d['base']))
print('root end:', hex(d['end']))
print('root span:', hex(d['span']), '=', d['span'])
print('root entry:', hex(d['entry']))
print('root filetype:', d['header']['filetype'])
print('member entry:', hex(d['member']['entry']), 'entries_match:', d['member']['entries_match'])
# compute the 2MB-aligned offset and physical load base
BLOCK = 2 << 20
base = d['base']
offset = base % BLOCK
print()
print('VA base % 2MB (offset):', hex(offset))
print('descriptor_start 0x8c0000000 + offset = pa =', hex(0x8c0000000 + offset))
PY
echo "READ_LAYOUT_DONE"
