#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/audit-bundle-keys.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
B="$W/dist/audit-bundle.txt"
grep -n '^===== 文件:' "$B" | grep -E 'docs/|run\.log|prelink\.log|kernel-bootstrap|iphone-local|green-target|STATUS|AI-HANDOFF|ROOT-SUKISU' | head -30
echo
echo "total file separators: $(grep -c '^===== 文件:' "$B")"
echo "AUDIT_BUNDLE_KEYS_DONE"
