#!/usr/bin/env bash
# Install the iPhone OS profile into the local fork's profiles/os (local only: no commit, no push)
# so the real resolver path — the one the macOS workflow uses — can select it without a temp mount.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fork-profile-install.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
SRC="$W/device-repos/UniXNU-chenfeng27/profiles/os/ios-27.0.1-24A446"
DST="$HOME/UniXNU-fork/profiles/os/ios-27.0.1-24A446"

echo "=== source ==="
find "$SRC" -type f | sort
echo
mkdir -p "$DST"
cp -a "$SRC/." "$DST/"
echo "=== installed ==="
find "$DST" -type f | sort
echo
echo "=== fork status (must stay local) ==="
git -C "$HOME/UniXNU-fork" status --short | head -10

echo
echo "=== resolve target with the fork's own profile (no temp mount) ==="
cd "$HOME/UniXNU" || exit 1
BOARD="$W/device-repos/UniXNU-chenfeng27"
./unixnu defconfig chenfeng27_defconfig -D "$BOARD" --os ios-27.0.1-24A446 2>&1 | tail -3
echo "defconfig rc=$?"
./unixnu status --json -D "$BOARD" --os ios-27.0.1-24A446 2>/dev/null | python3 -c '
import json, sys
raw = sys.stdin.read(); data = json.loads(raw[raw.find("{"):])
spec = data["board"]; pre = spec["kernel"]["prelink"]
print("os profile   :", data["profiles"]["os"])
print("output       :", data["output"])
print("ipsw product :", spec["ipsw"]["product"])
print("device class :", spec["ipsw"]["device_class"])
print("build        :", spec["ipsw"]["build"])
print("prelink pin  :", pre["kernelcache_sha256"])
print("policy       :", pre.get("regression_policy"))
print("fragments    :", spec["kernel"]["config_fragments"])
'
echo "FORK_PROFILE_INSTALL_DONE"
