#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/owned-memory.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== where owned-memory-size comes from =="
grep -rn "owned_memory_size\|owned-memory-size" scripts/unixnu/*.py | head -10
echo
echo "== the default it uses =="
grep -rn -B6 -A10 "owned-memory-size" scripts/unixnu/payload.py | head -40
echo "OWNED_MEMORY_DONE"
