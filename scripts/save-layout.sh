#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/save-layout.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTPS_PROXY="http://$GW:7890"

P=$(find "$W/build-logs/ci-macos/artifacts" -name 'prelink.log' | head -1)
DEST="$W/build-logs/sm8635/ios-27.0.1-24A446"
sed 's/\x1b\[[0-9;]*m//g' "$P" | awk '/===== macho layout: /{f=1} f{print} /===== end of macho layout =====/{f=0}' > "$DEST/kernel-macho-layout.txt"

python3 - "$DEST/kernel-macho-layout.txt" "$DEST/kernel-macho-layout.json" <<'PY'
import json, re, sys
txt = open(sys.argv[1]).read()
m = re.search(r'===== macho layout: [^\n]*\n(.*?)\n===== end of macho layout', txt, re.S)
d = json.loads(m.group(1))
json.dump(d, open(sys.argv[2], 'w'), indent=2)
print('saved kernel-macho-layout.json')
print('root filetype:', d['header']['filetype'], '| member filetype:', d['member']['header']['filetype'])
print('entries_match:', d['member']['entries_match'])
PY
echo "SAVE_LAYOUT_DONE"
