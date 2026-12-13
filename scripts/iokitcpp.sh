#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/iokitcpp.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "== conf dirs =="
ls "$X/bsd/conf" | head -20
echo "-- where is iokitcpp mentioned --"
grep -rln "iokitcpp" "$X/bsd/conf" "$X/osfmk/conf" "$X/iokit/conf" 2>/dev/null | head
echo
echo "== current kernel config file for the build =="
grep -rn "KERNEL_CONFIGS\|xtra_config\|CONFIG_FILE" "$HOME/UniXNU/out/chenfeng/tree/scripts/build-xnu-4k-baseline.sh" | head -10
echo
echo "== the DEVELOPMENT config used =="
find "$X" -maxdepth 3 -name "DEVELOPMENT*" -o -maxdepth 3 -name "BCM2837*" | head -10
echo "IOKITCPP_DONE"
