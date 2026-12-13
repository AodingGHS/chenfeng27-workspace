#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-images-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W/out" || exit 1
for f in vendor_boot-chenfeng-ipad-ufsprobe10.img vendor_boot-chenfeng-ipad-ufsprobe11.img vendor_boot-chenfeng-ipad-ufsroot1.img vendor_boot-chenfeng-ipad-ufs4.img; do
  if [ -f "$f" ]; then
    printf '%-46s %10s  %s\n' "$f" "$(stat -c%s "$f")" "$(sha256sum "$f" | cut -c1-24)"
  else
    printf '%-46s missing\n' "$f"
  fi
done
echo
echo "kernel: $(sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null | cut -c1-24)"
echo "NativeUfs strings in kernel: $(strings "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null | grep -c NativeUfs)"
echo
echo "=== boot args recorded in each payload build ==="
grep -h 'kernel args' "$W"/build-logs/run/ufsprobe10_payload.log "$W"/build-logs/run/ufsprobe11_payload.log "$W"/build-logs/run/ufsroot1_payload.log 2>/dev/null | sed 's/^\(.\{150\}\).*/\1/'
echo "UFS_IMAGES_CHECK_DONE"
