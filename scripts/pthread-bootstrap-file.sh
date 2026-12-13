#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/pthread-bootstrap-file.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

TREE="$HOME/UniXNU/out/chenfeng/tree"
echo "== which patch creates source_pthread_bootstrap.c =="
grep -rln "source_pthread_bootstrap" "$TREE/patches" 2>/dev/null | head -5
grep -rn "source_pthread_bootstrap" "$TREE/scripts/build-libpthread-kernel.py" 2>/dev/null | head -5
echo
echo "== what the archive script expects =="
sed -n '1,40p' "$TREE/scripts/build-libpthread-kernel.py" 2>/dev/null
echo "PTHREAD_BOOTSTRAP_FILE_DONE"
