#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/payload-adt-check.log"
RUN="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$RUN"
exec >"$LOG" 2>&1
echo "=== tools for FAT images ==="
for t in mcopy mdir 7z 7za; do p=$(command -v $t 2>/dev/null); echo "  $t -> ${p:-missing}"; done
echo
IMG="$HOME/UniXNU/out/chenfeng/payload/payload.img"
echo "payload: $(ls -l "$IMG" 2>/dev/null | awk '{print $5" bytes"}')"
echo
echo "=== extract the ADT with mtools if possible ==="
if command -v mcopy >/dev/null 2>&1; then
  rm -f "$RUN/kernel.macho.adt" "$RUN/kernel.macho"
  MTOOLS_SKIP_CHECK=1 mcopy -i "$IMG" ::/EFI/UniXNU/Payloads/kernel.macho.adt "$RUN/kernel.macho.adt" 2>&1 | head -3
  MTOOLS_SKIP_CHECK=1 mcopy -i "$IMG" ::/EFI/UniXNU/Payloads/kernel.macho "$RUN/kernel.macho" 2>&1 | head -3
  ls -l "$RUN/kernel.macho.adt" "$RUN/kernel.macho" 2>/dev/null
else
  echo "mtools missing"
fi
echo "PAYLOAD_ADT_CHECK_DONE"
