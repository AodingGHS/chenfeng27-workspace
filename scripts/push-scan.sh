#!/usr/bin/env bash
# Decide what is audit-relevant code vs. binary blobs, and scan for secrets before pushing.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/push-scan.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== ios27 file types (by extension, size) ==="
find "$W/ios27" -type f | sed "s#.*/##" | awk -F. '{if (NF>1) ext=$NF; else ext="(none)"} {print ext}' | sort | uniq -c | sort -rn | head -20
echo "ios27 biggest files:"
find "$W/ios27" -type f -printf '%s\t%p\n' | sort -rn | head -12 | sed "s#$W/##"

echo
echo "=== payload contents ==="
find "$W/payload" -maxdepth 2 -type f -printf '%s\t%p\n' 2>/dev/null | sed "s#$W/##" | head -20

echo
echo "=== build-logs: text vs binary ==="
find "$W/build-logs" -type f -printf '%s\t%p\n' 2>/dev/null | sort -rn | head -15 | sed "s#$W/##"

echo
echo "=== context-from-phone contents ==="
find "$W/context-from-phone" -type f -printf '%s\t%p\n' 2>/dev/null | sed "s#$W/##" | head -20

echo
echo "=== secret scan (workspace code + docs, not repos) ==="
grep -rInE 'ghp_[A-Za-z0-9]{20,}|sk-[A-Za-z0-9]{20,}|github_pat_|AKIA[0-9A-Z]{16}|-----BEGIN (RSA|OPENSSH|EC) PRIVATE KEY|token[[:space:]]*=[[:space:]]*[A-Za-z0-9]{20,}' \
  "$W"/ios27 "$W"/scripts "$W"/*.md "$W"/payload "$W"/twrp-device-tree "$W"/ref-peridotPkg \
  "$W"/chenfeng-handoff "$W"/chenfeng-mu "$W"/chenfeng-m1 "$W"/context-from-phone \
  2>/dev/null | grep -vE 'ghp_[A-Za-z0-9]{0,19}$' | head -30 || echo "  (none found)"
echo
echo "=== serial-like identifiers in context-from-phone ==="
grep -rInE '<device-serial>|24053PY09C|[0-9A-F]{15,}' "$W/context-from-phone" 2>/dev/null | head -10 || echo "  (none)"
echo
echo "PUSH_SCAN_DONE"
