#!/usr/bin/env bash
# Point the board's default OS profile at the iPhone target in the local working tree, then resolve
# exactly the way the macOS workflow does (no --os flag). Local change only: nothing is pushed.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/default-profile-switch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
BOARD="$W/device-repos/UniXNU-chenfeng27"

cd "$BOARD" || exit 1
cp board.toml /tmp/board.toml.before-default-switch
python3 - <<'PY'
import pathlib
p = pathlib.Path('board.toml')
t = p.read_text()
old = '"os_profile" = "ipados-27.0.1-24A446"'
new = '"os_profile" = "ios-27.0.1-24A446"'
if new in t:
    print('os_profile already the iPhone target')
else:
    assert old in t, 'os_profile anchor'
    p.write_text(t.replace(old, new, 1))
    print('os_profile -> ios-27.0.1-24A446 (local working tree)')
PY
git -C "$BOARD" status --short

echo
echo "=== workflow path: status with no --os ==="
cd "$HOME/UniXNU-fork" || exit 1
./unixnu status --json -D "$BOARD" 2>/dev/null | python3 -c '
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
echo "=== defconfig with no --os ==="
./unixnu defconfig chenfeng27_defconfig -D "$BOARD" 2>&1 | tail -3
echo "rc=$?"
echo "DEFAULT_PROFILE_SWITCH_DONE"
