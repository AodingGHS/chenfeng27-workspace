#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/physmap.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "== phystokv / physmap in arm64 pmap =="
grep -rn "phystokv\|PHYSMAP\|physmap" "$X/osfmk/arm64" 2>/dev/null | head -20
echo
echo "== where the linear map is established =="
grep -rn "0xfffffff8\|LINEAR\|linear" "$X/osfmk/arm64/pmap.c" 2>/dev/null | head -10
echo
echo "== arm-io node in the QEMU ADT generator (what ranges the kernel learns) =="
sed -n '120,140p' "$HOME/UniXNU/scripts/qemu-entry/make-dt.py"
echo "PHYSMAP_DONE"
