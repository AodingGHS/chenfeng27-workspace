#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/payload-toml-trust.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
echo "== payload volumes files =="
MTOOLS_SKIP_CHECK=1 mdir -i "$PL" -/ :: 2>/dev/null | grep -i -E "toml|json|trust|kernel" | head -10
echo
echo "== unixnu.toml inside the payload =="
rm -f /tmp/payload.toml
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/unixnu.toml /tmp/payload.toml 2>/dev/null
cat /tmp/payload.toml 2>/dev/null
echo
echo "== payload.json =="
cat "$HOME/UniXNU/out/chenfeng/payload/payload.json" 2>/dev/null | head -30
echo "PAYLOAD_TOML_TRUST_DONE"
