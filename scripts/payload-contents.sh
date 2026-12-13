#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/payload-contents.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

P="$W/out/chenfeng-payload-xnu.img"
echo "== volume info =="
minfo -i "$P" :: | grep -iE "disk type|size|cluster" | head -5
echo "== tree =="
mdir -i "$P" -/ :: 2>/dev/null | head -25
echo "== unixnu.toml entries =="
mtype -i "$P" ::/EFI/UniXNU/unixnu.toml 2>/dev/null | sed -n '1,40p'
echo "== payload files and sizes =="
for f in ::/EFI/UniXNU/Payloads/kernel.macho ::/EFI/UniXNU/Payloads/kernel.macho.adt; do
  printf '%-46s ' "$f"
  mdir -i "$P" "$f" 2>/dev/null | tail -1
done
echo "PAYLOAD_CONTENTS_DONE"
