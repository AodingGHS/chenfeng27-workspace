#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/audit-bundle-inspect.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
B="$W/dist/audit-bundle.txt"
echo "=== size ==="
du -h "$B"
echo "lines: $(wc -l < "$B")"
echo
echo "=== section headers ==="
grep -n '##########################' "$B"
echo
echo "=== file separators (sections A + D) ==="
grep -c '^===== 文件:' "$B"
echo
echo "=== size contribution by section (approx, via line offsets) ==="
grep -n '##########################\|^##########################' "$B" | while IFS=: read -r line txt; do echo "$line : $txt"; done
echo
echo "=== last 30 lines ==="
tail -30 "$B"
echo "AUDIT_BUNDLE_INSPECT_DONE"
