#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/trustcache-unwrap.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

SRC="$HOME/UniXNU/out/ipsw/20H392/087-86698-044.dmg.trustcache"
OUT="/tmp/chenfeng-trustcache.bundle"
python3 "$W/scripts/unwrap-trustcache.py" "$SRC" "$OUT"
echo
echo "== validate the unwrapped bundle =="
python3 "$W/scripts/validate-trustcache.py" "$OUT"
echo "rc=$?"
echo
echo "== sha256 of the bundle =="
sha256sum "$OUT"
echo "TRUSTCACHE_UNWRAP_DONE"
