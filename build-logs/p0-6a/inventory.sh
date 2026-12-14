#!/usr/bin/env bash
# P0-6A step 0: inventory current state (images, staging trees, disk space, git state).
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-6a"
mkdir -p "$O"
LOG="$O/inventory.log"
exec >"$LOG" 2>&1
echo "inventory at $(date -Iseconds)"
echo
echo "=== disk space ==="
df -h /home/sx /mnt/e 2>/dev/null | sed 's/  */ /g'
echo
echo "=== local staging trees ==="
for d in /home/sx/chenfeng-local/*/; do echo "--- $d"; du -sh "$d" 2>/dev/null; done
echo
echo "=== p04diag staging top ==="
ls -la /home/sx/chenfeng-local/p04diag 2>/dev/null
echo
echo "=== images in out/ ==="
ls -l "$W/out/"*.img 2>/dev/null
echo
echo "=== image hashes ==="
sha256sum "$W/out/Mu-chenfeng-p04-diag"*.img 2>/dev/null
echo
echo "=== workspace git state ==="
cd "$W" && git status --short 2>/dev/null | head -20
git log --oneline -3 2>/dev/null
echo
echo "=== build-logs dirs ==="
ls -d "$W/build-logs"/*/ 2>/dev/null
echo "INVENTORY_DONE"
