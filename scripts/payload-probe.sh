#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/payload-probe.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
IMG="$HOME/UniXNU/out/chenfeng/payload/payload.img"
echo "=== $IMG ==="
ls -l "$IMG"
python3 - "$IMG" <<'PY'
import struct, sys
d = open(sys.argv[1], 'rb').read(4096)
print('  boot sig 55AA :', d[510:512].hex())
print('  oem           :', d[3:11])
print('  fs type (off 54):', d[54:62])
print('  fs type (off 82):', d[82:90])
print('  first 16 bytes :', d[:16].hex())
# FAT root dir offset helper: report whether "EFI" appears in the first 512 KiB
blob = open(sys.argv[1], 'rb').read(512 * 1024)
print('  "EFI" present in first 512 KiB:', b'EFI' in blob)
print('  "Payloads" present:', b'Payloads' in blob)
PY
echo "PAYLOAD_PROBE_DONE"
