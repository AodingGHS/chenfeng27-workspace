#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/misc-rebuild.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import struct, zlib, pathlib

# AOSP bootloader_control (64 bytes) lives at offset 0x800 in misc on A/B devices:
#   slot_suffix[4], magic u32, version u8, nb_slot u8, recovery_tries u8, reserved[9],
#   slot_info[4] {priority,tries,successful,bootable}, reserved2[24], crc32_le u32
image = bytearray(4 * 1024 * 1024)
base = 0x800
struct.pack_into('<4s', image, base, b'_a')
struct.pack_into('<I', image, base + 4, 0x42414342)      # BOOT_LOADER_CONTROL_MAGIC
image[base + 8] = 1                                      # version
image[base + 9] = 2                                      # nb_slot
image[base + 10] = 7                                     # recovery_tries_remaining
# slot A (active): priority 15, tries 15, successful, bootable
image[base + 20:base + 24] = bytes([15, 15, 1, 1])
# slot B: not preferred
image[base + 24:base + 28] = bytes([0, 0, 1, 1])
crc = zlib.crc32(bytes(image[base:base + 60])) & 0xffffffff
struct.pack_into('<I', image, base + 60, crc)
out = pathlib.Path('/mnt/c/cf/misc-fixed.img')
out.write_bytes(image)
print('misc image', out, len(image), 'bytes, bootloader_control crc=%08x' % crc)
PY
ls -l /mnt/c/cf/misc-fixed.img
echo "MISC_REBUILD_DONE"
