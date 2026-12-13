#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/ld64.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

T="$HOME/UniXNU/out/chenfeng/tree"
echo "== which ld is installed in the toolchain =="
ls -l /opt/unixnu-linux/CommandLineTools/usr/bin/ld* /opt/unixnu-linux/XcodeDefault.xctoolchain/usr/bin/ld* 2>/dev/null | head
echo "-- /usr/bin/ld --"
ls -l /usr/bin/ld /usr/bin/ld64* 2>/dev/null | head
echo
echo "== makedefs link flags hooks =="
grep -rn "EXTRA_LDFLAGS\|OTHER_LDFLAGS\|KERNEL_LDFLAGS\|undefined dynamic_lookup" "$T/.cache/xnu-work/makedefs/"*.mk "$T/.cache/xnu-work/makedefs/"* 2>/dev/null | head -10
echo
echo "== does anything define the hook in the tree =="
grep -rn "arm64_platform_sleep_hook" "$T" --include=*.c --include=*.cpp --include=*.h 2>/dev/null | grep -v "\.cache/xnu-work" | head
echo "LD64_DONE"
