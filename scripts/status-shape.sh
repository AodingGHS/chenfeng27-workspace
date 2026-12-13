#!/usr/bin/env bash
# Inspect what `unixnu status --json` exposes for the board, so the selection test asserts real fields.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-shape.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$HOME/UniXNU" || exit 1
./unixnu status --json -D "$W/device-repos/UniXNU-chenfeng27" 2>/dev/null | python3 -c '
import json, sys
raw = sys.stdin.read()
start = raw.find("{")
data = json.loads(raw[start:])
print("top keys:", sorted(data))
print()
for key in ("profiles", "board", "configuration_sources"):
    print("==", key)
    print(json.dumps(data.get(key), indent=2, ensure_ascii=False)[:1600])
print()
print("os_profile:", data.get("board", {}).get("board", {}).get("os_profile"))
print("ipsw:", json.dumps(data.get("board", {}).get("ipsw"), indent=2)[:400])
print("kernel.prelink:", json.dumps(data.get("board", {}).get("kernel", {}).get("prelink"), indent=2)[:400])
'
echo "STATUS_SHAPE_DONE"
