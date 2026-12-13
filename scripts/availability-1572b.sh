#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/availability-1572b.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
SRC="$HOME/chenfeng-local/ios27/AvailabilityVersions"
DST="$HOME/chenfeng-local/ios27/availability-157.2"
ls "$SRC" | head -12
echo
echo "=== copy the DSL next to the tool ==="
cp -f "$SRC/availability.dsl" "$DST/availability.dsl"
[ -d "$SRC/templates" ] && cp -a "$SRC/templates" "$DST/templates"
ls -l "$DST"
echo
echo "=== run again ==="
"$DST/availability" --ios > "$DST/ios-versions.txt" 2>&1
head -c 200 "$DST/ios-versions.txt"; echo
echo "ios tokens: $(wc -w < "$DST/ios-versions.txt")"
echo "last ios: $(tr ' ' '\n' < "$DST/ios-versions.txt" | tail -1)"
"$DST/availability" --sets > "$DST/sets.yaml" 2>&1
echo "sets lines: $(wc -l < "$DST/sets.yaml")"
tail -4 "$DST/sets.yaml"
echo
sha256sum "$DST/availability" "$DST/availability.dsl" "$DST/ios-versions.txt" | sed 's#/home/sx#~#'
echo "AVAILABILITY_1572B_DONE"
