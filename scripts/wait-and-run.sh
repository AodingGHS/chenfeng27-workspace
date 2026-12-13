#!/usr/bin/env bash
# Wait for the XNU toolchain, then run stage C (IPSW -> kernel -> payload) and the image packaging.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/watcher.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "===== watcher start $(date) ====="
for i in $(seq 1 240); do
  if [ -x /opt/unixnu-linux/bin/lzfse ] || command -v lzfse >/dev/null 2>&1; then
    echo "toolchain ready after $((i*30)) s"
    break
  fi
  sleep 30
done

echo "lzfse: $(command -v lzfse || echo missing)"
ls /opt/unixnu-linux 2>/dev/null | head -10

echo "===== stage C ====="
bash "$W/scripts/stage-c.sh"

echo "===== images ====="
bash "$W/scripts/make-images.sh"

echo "===== watcher done $(date) ====="
