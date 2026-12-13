#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/verify2.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate

echo "== boot.img (header v4 layout) =="
python3 - <<'EOF'
import struct
b = open("Mu-chenfeng.img", "rb").read()
print("file size     ", len(b))
print("magic         ", b[:8])
kernel_size, ramdisk_size, os_version, header_size = struct.unpack_from("<IIII", b, 8)
header_version, = struct.unpack_from("<I", b, 40)
print("kernel_size   ", kernel_size, hex(kernel_size))
print("ramdisk_size  ", ramdisk_size)
print("os_version raw", hex(os_version),
      f"-> {os_version >> 25}.{(os_version >> 18) & 0x7f}.{(os_version >> 11) & 0x7f}"
      f" patch {os_version & 0x7ff:04d}-{(os_version >> 4) & 0x7f:02d}")
print("header_size   ", header_size)
print("header_version", header_version)
cmd = b[44:44 + header_size - 44].split(b"\x00")[0]
print("cmdline       ", cmd.decode(errors="replace") or "(empty)")
print("page size (v4) = 4096 implied, kernel starts at", 4096)
print("first 8 bytes at 4096:", b[4096:4104])
EOF

echo "== PCD values recorded during build =="
grep -rn "PcdFrameBufferWidth\|PcdFrameBufferHeight\|PcdSmbiosSystemModel\b" \
  Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/*/*/AutoGen.h 2>/dev/null | head -8
echo "-- build report --"
ls Build/chenfengPkg/RELEASE_CLANGPDB/ | head -20
grep -rn "FrameBuffer" Build/chenfengPkg/RELEASE_CLANGPDB/*.txt 2>/dev/null | head -6

echo "== UTF-16 SMBIOS strings in the uncompressed FV =="
python3 - <<'EOF'
fd = open("Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd", "rb").read()
for s in ("Xiaomi Civi 4 Pro", "chenfeng", "Civi_4_Pro_chenfeng"):
    u16 = s.encode("utf-16-le")
    print(f"{s:24} utf16={fd.count(u16)}  ascii={fd.count(s.encode())}")
EOF
echo "VERIFY2_DONE"
