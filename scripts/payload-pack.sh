#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/payload-pack.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== which script packs the payload image =="
grep -rln "payload.img" "$HOME/UniXNU/scripts" 2>/dev/null | head -5
echo "---"
grep -rn "payload.img\|fat32\|FAT32\|mkfs" "$HOME/UniXNU/scripts/build-payload.py" 2>/dev/null | head -20
echo "--- staging dir ----"
ls -l "$HOME/UniXNU/out/chenfeng/payload/" 2>/dev/null | head
ls -l "$HOME/UniXNU/out/chenfeng/payload/stage/EFI/UniXNU/Payloads/" 2>/dev/null | head
echo "PAYLOAD_PACK_DONE"
