#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bundle-trust.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

S="$HOME/UniXNU/out/chenfeng/tree/scripts/bundle-ipsw-trust.py"
echo "== head of the bundler =="
sed -n '1,40p' "$S"
echo
echo "== run it with the IPSW dir =="
python3 "$S" --help 2>&1 | head -10
echo "BUNDLE_TRUST_DONE"
