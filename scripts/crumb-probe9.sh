#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe9.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
U="$HOME/UniXNU"
echo "=== patches/xnu ==="
ls -la "$U/patches/xnu" | head -40
echo
echo "=== series? ==="
ls "$U/patches/xnu/series" 2>/dev/null && cat "$U/patches/xnu/series"
echo
echo "=== save-xnu-patch.py ==="
cat "$U/scripts/save-xnu-patch.py"
echo
echo "=== linux/prepare-xnu.py (head 80) ==="
head -80 "$U/scripts/linux/prepare-xnu.py"
echo "CRUMB_PROBE9_DONE"
