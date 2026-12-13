#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/final-artifacts.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
rm -f /tmp/fk.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/fk.macho 2>/dev/null
echo "payload kernel sha256:"; sha256sum /tmp/fk.macho
echo
echo "payload.json:"; cat "$HOME/UniXNU/out/chenfeng/payload/payload.json" 2>/dev/null
echo
echo "vendor_boot sha256:"; sha256sum "$W/out/vendor_boot-chenfeng-xnu.img"
echo
echo "all out/ artifacts:"
ls -l "$W/out" | head -20
echo "FINAL_ARTIFACTS_DONE"
