#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/trust-bundle-durable.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

BUNDLE="$W/out/chenfeng-trust.bundle"
S="$HOME/UniXNU/out/chenfeng/tree/scripts/bundle-ipsw-trust.py"
A="$HOME/UniXNU/out/ipsw/20H392/087-86698-044.dmg.trustcache"
B="$HOME/UniXNU/out/ipsw/20H392/087-86593-047.dmg.trustcache"
python3 "$S" "$BUNDLE" "$A" "$B" 2>&1 | tail -2
ls -l "$BUNDLE"
sha256sum "$BUNDLE"
python3 "$W/scripts/validate-trustcache.py" "$BUNDLE" 2>&1 | tail -2
echo "TRUST_BUNDLE_DURABLE_DONE"
