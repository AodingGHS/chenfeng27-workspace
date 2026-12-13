#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/iouserserver.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "== iokit conf entry for IOUserServer =="
grep -rn "IOUserServer" "$X/iokit/conf/files" "$X/iokit/conf/files.arm64" 2>/dev/null | head
echo
echo "== implementation site =="
grep -rn "IORPCMessageFromMach" "$X/iokit" --include=*.cpp | head -5
echo
echo "== guards in IOUserServer.cpp head =="
sed -n '1,40p' "$X/iokit/Kernel/IOUserServer.cpp"
echo
echo "== does the kernel config set anything DRIVERKIT-ish =="
grep -rn "DRIVERKIT" "$X/osfmk/conf/" "$X/bsd/conf/" 2>/dev/null | head -8
echo "IOUSERSERVER_DONE"
