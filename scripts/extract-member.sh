#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/extract-member.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
RUN=49162041048
DEST="$W/build-logs/ci-macos/artifacts"

rm -rf "$DEST"/*
"$GH" run download "$RUN" -R AodingGHS/UniXNU -D "$DEST" 2>&1 | tail -2
P=$(find "$DEST" -name 'prelink.log' | head -1)
echo "prelink.log: $P"

sed 's/\x1b\[[0-9;]*m//g' "$P" | awk '/===== macho layout: /{f=1} f{print} /===== end of macho layout =====/{f=0}' > /tmp/new-layout.txt
python3 - <<'PY'
import json
txt = open('/tmp/new-layout.txt').read()
start = txt.index('{')
d = json.loads(txt[start:])
print('sha256:', d['sha256'])
print('bytes:', d['bytes'])
print('root filetype:', d['header']['filetype'])
print('root entry:', hex(d['entry']))
print('root span:', hex(d['span']), '=', d['span'])
print('root accepted:', d['accepted'])
m = d.get('member')
if m:
    print()
    print('MEMBER header filetype:', m['header']['filetype'])
    print('MEMBER entry:', hex(m['entry']))
    print('MEMBER entries_match:', m['entries_match'])
    print('MEMBER entry_executable:', m['checks']['entry_executable'])
    print('MEMBER base_page_aligned:', m['checks']['base_page_aligned'])
    print('MEMBER span:', hex(m['span']))
    print('MEMBER accepted:', m['accepted'])
PY
echo "EXTRACT_MEMBER_DONE"
