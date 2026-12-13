#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/iorpc.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

K="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
echo "== kernel image =="
ls -l "$K" 2>/dev/null
echo "== symbol present? =="
nm -g "$K" 2>/dev/null | grep -i "IORPCMessageFromMach" | head -5
echo "-- any IORPC symbols --"
nm -g "$K" 2>/dev/null | grep -c "IORPC"
echo
echo "== where defined in source =="
grep -rn "IORPCMessageFromMach" "$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/iokit" 2>/dev/null | head -10
echo
echo "== guard context =="
F=$(grep -rl "IORPCMessageFromMach" "$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/iokit" 2>/dev/null | head -1)
echo "file: $F"
[ -n "$F" ] && grep -n -B6 -A6 "IORPCMessageFromMach" "$F" | head -40
echo "IORPC_DONE"
