#!/usr/bin/env bash
# Resolve the iPhone group through the fork, which is the checkout the macOS workflow builds.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fork-resolve.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$HOME/UniXNU-fork" || exit 1
echo "fork HEAD: $(git rev-parse --short HEAD)"
BOARD="$W/device-repos/UniXNU-chenfeng27"

echo
echo "=== target group: --os ios-27.0.1-24A446 ==="
./unixnu defconfig chenfeng27_defconfig -D "$BOARD" --os ios-27.0.1-24A446 2>&1 | tail -3
echo "defconfig rc=$?"
./unixnu status --json -D "$BOARD" --os ios-27.0.1-24A446 2>/dev/null | python3 -c '
import json, sys
raw = sys.stdin.read(); data = json.loads(raw[raw.find("{"):])
spec = data["board"]; pre = spec["kernel"]["prelink"]
print("os profile   :", data["profiles"]["os"])
print("output       :", data["output"])
print("ipsw         :", spec["ipsw"]["product"], spec["ipsw"]["device_class"], spec["ipsw"]["build"])
print("fragments    :", spec["kernel"]["config_fragments"])
print("prelink pin  :", pre["kernelcache_sha256"])
print("policy       :", pre.get("regression_policy"))
'

echo
echo "=== reference group: --os ipados-27.0.1-24A446 ==="
./unixnu defconfig chenfeng27_defconfig -D "$BOARD" --os ipados-27.0.1-24A446 2>&1 | tail -2
./unixnu status --json -D "$BOARD" --os ipados-27.0.1-24A446 2>/dev/null | python3 -c '
import json, sys
raw = sys.stdin.read(); data = json.loads(raw[raw.find("{"):])
spec = data["board"]; pre = spec["kernel"]["prelink"]
print("os profile   :", data["profiles"]["os"])
print("output       :", data["output"])
print("ipsw         :", spec["ipsw"]["product"], spec["ipsw"]["device_class"], spec["ipsw"]["build"])
print("prelink pin  :", pre["kernelcache_sha256"])
'

echo
echo "=== default (no --os): what the workflow would pick today ==="
./unixnu status --json -D "$BOARD" 2>/dev/null | python3 -c '
import json, sys
raw = sys.stdin.read(); data = json.loads(raw[raw.find("{"):])
print("os profile   :", data["profiles"]["os"])
print("board os_profile:", data["board"]["board"]["os_profile"])
'
echo "FORK_RESOLVE_DONE"
