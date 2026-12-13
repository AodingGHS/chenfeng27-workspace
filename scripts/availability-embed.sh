#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/availability-embed.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
DST="$HOME/chenfeng-local/ios27/availability-157.2"
cd "$DST" || exit 1
echo "=== try --preprocess on the tool itself ==="
./availability --preprocess availability > /tmp/av-embedded 2>/tmp/av-embedded.err
echo "rc=$?"
head -3 /tmp/av-embedded.err
wc -c /tmp/av-embedded
head -3 /tmp/av-embedded
if [ -s /tmp/av-embedded ] && head -1 /tmp/av-embedded | grep -q '^#!'; then
  cp /tmp/av-embedded "$DST/availability-embedded"
  chmod +x "$DST/availability-embedded"
  echo
  echo "=== run the embedded tool from an unrelated directory ==="
  (cd /tmp && "$DST/availability-embedded" --ios | tr ' ' '\n' | tail -3)
  echo "rc=$?"
  echo
  echo "=== embedded tool is self-contained (no dsl needed) ==="
  ls -l "$DST/availability-embedded"
  sha256sum "$DST/availability-embedded" | sed 's#/home/sx#~#'
fi
echo "AVAILABILITY_EMBED_DONE"
