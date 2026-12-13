#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/payload-marker.log"
TMP="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$TMP"
exec >"$LOG" 2>&1
PAY="$HOME/UniXNU/out/chenfeng/payload/payload.img"
FB="$TMP/payload-fastboot.img"
cp -f "$PAY" "$FB"
printf 'reboot to fastboot\n' > "$TMP/fastboot.marker"
echo "=== before ==="
MTOOLS_SKIP_CHECK=1 mdir -i "$FB" ::/EFI/UniXNU/Payloads 2>&1 | head -8
echo "=== copy ==="
MTOOLS_SKIP_CHECK=1 mcopy -v -o -i "$FB" "$TMP/fastboot.marker" ::/EFI/UniXNU/Payloads/fastboot 2>&1 | tail -6
echo "rc=$?"
echo "=== after ==="
MTOOLS_SKIP_CHECK=1 mdir -i "$FB" ::/EFI/UniXNU/Payloads 2>&1 | head -10
echo "PAYLOAD_MARKER_DONE"
