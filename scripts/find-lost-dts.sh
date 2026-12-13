#!/usr/bin/env bash
# Look for the lost board DTS in git's object database (dangling blobs) or in stray build copies.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/find-lost-dts.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W/device-repos/UniXNU-chenfeng27" || exit 1
echo "=== stash / reflog ==="
git stash list 2>&1 | head -5
git reflog --oneline 2>&1 | head -8
echo
echo "=== dangling objects ==="
git fsck --lost-found --dangling 2>/dev/null | head -20
echo
echo "=== search every blob for the CPU node text ==="
found=0
for obj in $(git rev-list --objects --all | awk '{print $1}' | sort -u); do
  [ "$(git cat-file -t "$obj" 2>/dev/null)" = "blob" ] || continue
  if git cat-file -p "$obj" 2>/dev/null | grep -q 'cpu@400'; then
    echo "--- candidate blob $obj ---"
    git cat-file -p "$obj" | head -25
    echo "  ($(git cat-file -p "$obj" | wc -l) lines)"
    found=$((found+1))
    [ "$found" -ge 3 ] && break
  fi
done
[ "$found" -eq 0 ] && echo "no blob with cpu@400 found in this repository's objects"
echo
echo "=== stray dts copies under build-logs / out ==="
find "$W/build-logs" "$W/out" -name '*.dts' -newermt '2026-12-13 19:00' 2>/dev/null | head -10
echo "FIND_LOST_DTS_DONE"
