#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/unixnu-trust-source.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

P="$HOME/UniXNU/package/UniXNUPkg"
echo "== package tree =="
ls "$P" 2>/dev/null | head -10
echo
echo "== files mentioning trust cache =="
grep -rln "rustcache\|rustCache" "$P" 2>/dev/null | head -10
echo
echo "== matches =="
grep -rn "rustcache\|rustCache" "$P" 2>/dev/null | head -20
echo "UNIXNU_TRUST_SOURCE_DONE"
