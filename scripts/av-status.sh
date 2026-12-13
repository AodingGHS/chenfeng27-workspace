#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/av-status.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
B="$HOME/chenfeng-local/ios27/AvailabilityVersions"
echo "=== local AvailabilityVersions ==="
find "$B" -maxdepth 2 2>/dev/null | head -20
echo
echo "=== feed remote ==="
git -C "$HOME/UniXNU/out/feeds/AvailabilityVersions-1c8ff76f" remote -v 2>/dev/null
git -C "$HOME/UniXNU/out/feeds/AvailabilityVersions-1c8ff76f" log --oneline -3 2>/dev/null
echo
echo "=== does the pinned commit exist here? ==="
git -C "$HOME/UniXNU/out/feeds/AvailabilityVersions-1c8ff76f" cat-file -t 149b1777f3e8c2133042d8e188f72e3adf6a7110 2>&1 | head -2
echo
echo "=== availability.pl content ==="
cat "$HOME/UniXNU/out/feeds/AvailabilityVersions-1c8ff76f/availability.pl" 2>/dev/null
echo
echo "=== proxy / network ==="
GW=$(ip route | awk '/^default/ {print $3; exit}')
echo "gateway: $GW"
echo "AV_STATUS_DONE"
