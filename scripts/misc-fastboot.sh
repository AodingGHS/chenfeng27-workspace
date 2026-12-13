#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/misc-fastboot.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import struct, zlib, pathlib

# Start from the known-good misc (valid bootloader_control at 0x800), then arm the BCB so every
# power cycle lands in fastboot instead of trying Android with our experimental vendor_boot.
base = pathlib.Path('/mnt/c/cf/misc-fixed.img').read_bytes()
image = bytearray(base)
struct.pack_into('<32s', image, 0, b'boot-fastboot')
struct.pack_into('<32s', image, 32, b'0')          # status
out = pathlib.Path('/mnt/c/cf/misc-fastboot.img')
out.write_bytes(image)
print('wrote', out, len(image), 'bytes')
print('BCB command:', image[0:32].split(b'\0')[0].decode())
crc = struct.unpack_from('<I', image, 0x800 + 60)[0]
print('bootloader_control crc preserved: %08x' % crc)
PY
ls -l /mnt/c/cf/misc-fastboot.img
echo "MISC_FASTBOOT_DONE"
