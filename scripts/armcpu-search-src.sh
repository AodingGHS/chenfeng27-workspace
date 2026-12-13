#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-search-src.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
echo "=== AppleARMCPU.cpp anywhere in the xnu feeds ==="
find "$HOME/UniXNU/out/feeds" "$HOME/UniXNU/refer" "$HOME/UniXNU/out/qemu/tree/.cache/xnu-work" -name 'AppleARMCPU*' 2>/dev/null | head
echo
echo "=== 'cluster-core-id' / 'cpu configuration' in any source ==="
grep -rln "cluster-core-id" "$HOME/UniXNU/out/feeds" "$HOME/UniXNU/refer" 2>/dev/null | head
echo
echo "=== our own sources that parse cpu topology ==="
grep -rn "ml_parse_cpu_topology\|cluster-core-id\|cpu-id" "$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/arm64/"*.c 2>/dev/null | head -10
echo "ARMCPU_SEARCH_SRC_DONE"
