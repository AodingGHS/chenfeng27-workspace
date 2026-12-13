#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/availability-1572.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
SRC="$HOME/chenfeng-local/ios27/AvailabilityVersions"
DST="$HOME/chenfeng-local/ios27/availability-157.2"
echo "=== verify the pinned checkout ==="
git -C "$SRC" log -1 --format='HEAD %H%n  %s' 
test "$(git -C "$SRC" rev-parse HEAD)" = 149b1777f3e8c2133042d8e188f72e3adf6a7110 || { echo "wrong commit"; exit 1; }
echo
echo "=== install a stable tool path (old cache untouched) ==="
mkdir -p "$DST"
cp -f "$SRC/availability" "$DST/availability"
cp -f "$SRC/availability.pl" "$DST/availability.pl"
chmod +x "$DST/availability" "$DST/availability.pl"
ls -l "$DST"
echo
echo "=== tool version behaviour ==="
"$DST/availability" --ios > "$DST/ios-versions.txt" 2>&1
echo "ios versions: $(wc -w < "$DST/ios-versions.txt") tokens, last: $(tr ' ' '\n' < "$DST/ios-versions.txt" | tail -1)"
"$DST/availability" --macos > "$DST/macos-versions.txt" 2>&1
echo "macos last: $(tr ' ' '\n' < "$DST/macos-versions.txt" | tail -1)"
"$DST/availability" --sets > "$DST/sets.yaml" 2>&1
echo "sets: $(grep -c '^[A-Za-z0-9_]*:' "$DST/sets.yaml") groups"
echo
echo "=== old cached tool for comparison (not modified) ==="
OLD="$HOME/UniXNU/out/chenfeng/tree/build/availability/availability"
"$OLD" --ios > /tmp/old-ios.txt 2>&1 || true
echo "old ios last: $(tr ' ' '\n' < /tmp/old-ios.txt | tail -1)"
echo
echo "=== hashes for the record ==="
sha256sum "$DST/availability" "$DST/availability.pl" "$DST/ios-versions.txt" | sed 's#/home/sx#~#'
echo "AVAILABILITY_1572_DONE"
