#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bundle-trust2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

S="$HOME/UniXNU/out/chenfeng/tree/scripts/bundle-ipsw-trust.py"
A="$HOME/UniXNU/out/ipsw/20H392/087-86698-044.dmg.trustcache"
B="$HOME/UniXNU/out/ipsw/20H392/087-86593-047.dmg.trustcache"
OUT="/tmp/chenfeng-trust.bundle"
echo "== try the big one as static =="
python3 "$S" "$OUT" "$A" 2>&1 | tail -4
echo "rc=$?"
ls -l "$OUT" 2>/dev/null
echo
echo "== try both =="
python3 "$S" "$OUT" "$A" "$B" 2>&1 | tail -4
echo "rc=$?"
ls -l "$OUT" 2>/dev/null
echo "BUNDLE_TRUST2_DONE"
