#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/trustcache-hashes.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== trust cache files and their sha256 =="
for f in "$HOME"/UniXNU/out/ipsw/20H392/*.trustcache; do
  printf '%-60s ' "$(basename "$f")"
  sha256sum "$f" | cut -d' ' -f1
done
echo
echo "== how the payload driver consumes trust_cache_sha256 =="
grep -rn "trust_cache_sha256\|trust-cache\|trustcache" "$HOME/UniXNU/scripts/unixnu/payload.py" 2>/dev/null | head -15
echo
echo "== payload build options mentioning trust cache =="
cd "$HOME/UniXNU" || exit 1
./unixnu build payload --help 2>&1 | grep -i -A1 trust | head -10
echo "TRUSTCACHE_HASHES_DONE"
