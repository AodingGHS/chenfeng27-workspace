#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ramdisk-codec.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU-fork"

echo "=== ramdisk_codec module location ==="
ls -l "$F/scripts/unixnu/"*codec* 2>/dev/null
find "$F" -name 'ramdisk_codec*' -not -path '*/out/*' 2>/dev/null | head
echo
echo "=== ramdisk_codec.py content ==="
cat "$F/scripts/unixnu/ramdisk_codec.py" 2>/dev/null | head -120
echo
echo "=== uefi-chunks format references ==="
grep -rn 'uefi-chunks\|UEFI-CHUNKS\|chunk' "$F/scripts/unixnu/ramdisk_codec.py" 2>/dev/null | head -20
echo "RAMDISK_CODEC_DONE"
