#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/extract-member2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
P=$(find "$W/build-logs/ci-macos/artifacts" -name 'prelink.log' | head -1)
sed 's/\x1b\[[0-9;]*m//g' "$P" | awk '/===== macho layout: /{f=1} f{print} /===== end of macho layout =====/{f=0}' > /tmp/new-layout.txt
echo "layout blocks: $(grep -c 'macho layout:' /tmp/new-layout.txt)"
python3 - <<'PY'
import json, re
txt = open('/tmp/new-layout.txt').read()
# Split on the block markers; each block is one JSON object (possibly pretty-printed on one line).
blocks = re.findall(r'===== macho layout: [^\n]*\n(.*?)\n===== end of macho layout', txt, re.S)
print('parsed blocks:', len(blocks))
for i, b in enumerate(blocks):
    d = json.loads(b)
    print(f'--- block {i} sha256={d["sha256"][:12]} bytes={d["bytes"]} root_filetype={d["header"]["filetype"]}')
    print(f'    root entry={hex(d["entry"])} span={hex(d["span"])} root_accepted={d["accepted"]}')
    m = d.get('member')
    if m:
        print(f'    member filetype={m["header"]["filetype"]} entry={hex(m["entry"])} '
              f'entries_match={m["entries_match"]} entry_exec={m["checks"]["entry_executable"]} '
              f'base_aligned={m["checks"]["base_page_aligned"]} accepted={m["accepted"]}')
    else:
        print('    (no member)')
PY
echo "EXTRACT_MEMBER2_DONE"
