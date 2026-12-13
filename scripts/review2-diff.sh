#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/review2-diff.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
UP="$HOME/chenfeng-local/drivers/ShengUfs-src"
LOC="$HOME/chenfeng-local/drivers/NativeUfs"
echo "upstream: $(git -C "$UP" rev-parse --short HEAD 2>/dev/null)"
echo
echo "=== files that differ ==="
for f in "$UP"/*.cpp "$UP"/*.h; do
  b=$(basename "$f")
  if [ -f "$LOC/$b" ]; then
    if ! cmp -s "$f" "$LOC/$b"; then
      added=$(diff -u "$f" "$LOC/$b" | grep -c '^+')
      removed=$(diff -u "$f" "$LOC/$b" | grep -c '^-')
      printf '%-24s +%-4s -%s\n' "$b" "$added" "$removed"
    fi
  fi
done
echo
echo "=== files only in our copy ==="
for f in "$LOC"/*.cpp "$LOC"/*.h; do
  b=$(basename "$f")
  [ -f "$UP/$b" ] || echo "  $b"
done
echo
echo "=== boot-arg switches referenced by our copy ==="
grep -o 'native-ufs-[a-z-]*' "$LOC"/*.cpp "$LOC"/*.h 2>/dev/null | sed 's/.*://' | sort -u
echo
echo "=== boot-arg switches referenced by upstream ==="
grep -o 'native-ufs-[a-z-]*' "$UP"/*.cpp "$UP"/*.h 2>/dev/null | sed 's/.*://' | sort -u
echo "REVIEW2_DIFF_DONE"
