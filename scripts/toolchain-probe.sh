#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/toolchain-probe.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== toolchain dirs =="
ls "$HOME/UniXNU/out/qemu/toolchain" 2>/dev/null | head -20
echo "---"
ls /opt/unixnu-linux/llvm/bin 2>/dev/null | head -20
echo "---"
find / -maxdepth 6 -name "lld-link" -type f 2>/dev/null | head -5
echo "---"
which clang lld-link llvm-objcopy 2>/dev/null
echo "TOOLCHAIN_PROBE_DONE"
