#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-swap-sheng.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
SRC="$HOME/chenfeng-local/drivers/ShengUfs-src"
DST="$HOME/chenfeng-local/drivers/NativeUfs"
echo "=== replace the odin copy with the SM8550 driver ==="
rm -rf "$DST"
mkdir -p "$DST"
cp -a "$SRC"/* "$DST"/
ls "$DST" | head -20
echo
echo "=== compatible match in the sheng driver ==="
grep -n 'sm8550-ufshc\|qcom,ufshc\|contains (text' "$DST/NativeUfs.cpp" | head -8
echo
echo "=== probe/root boot args ==="
grep -n 'PE_parse_boot_argn' "$DST/NativeUfs.cpp" | head -12
echo
echo "=== start() gating ==="
grep -n 'IOPlatformExpertDevice\|IOPlatformDevice\|rootMode' "$DST/NativeUfs.cpp" | head -10
echo "UFS_SWAP_SHENG_DONE"
