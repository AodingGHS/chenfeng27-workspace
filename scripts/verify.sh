#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/verify.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate

echo "== artifacts =="
ls -l Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd Mu-chenfeng.img Build/chenfengPkg/chenfeng-kernel BootShim/BootShim.bin

echo "== boot.img header =="
python3 - <<'EOF'
import struct
p = "Mu-chenfeng.img"
b = open(p, "rb").read()
print("file size      ", len(b))
print("magic          ", b[:8])
kernel_size, kernel_addr, ramdisk_size, ramdisk_addr, second_size, second_addr, tags_addr, page_size = struct.unpack_from("<IIIIIIII", b, 8)
os_version, = struct.unpack_from("<I", b, 40)
print("kernel_size    ", hex(kernel_size))
print("kernel_addr    ", hex(kernel_addr))
print("ramdisk_size   ", ramdisk_size)
print("second_size    ", second_size)
print("tags_addr      ", hex(tags_addr))
print("page_size      ", page_size)
print("os_version     ", f"{os_version>>25}.{(os_version>>18)&0x7f}.{(os_version>>11)&0x7f} patch {os_version&0x7ff:04d}")
if len(b) >= 1644:
    print("header_version ", b[1640:1644].decode(errors="replace"))
print("cmdline        ", b[608:608+512].split(b"\x00")[0].decode(errors="replace"))
EOF

echo "== SMBIOS strings inside the FD =="
for s in "Xiaomi Civi 4 Pro" "chenfeng" "Civi_4_Pro_chenfeng"; do
  printf '%-24s ' "$s"
  if grep -a -q "$s" Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd; then echo FOUND; else echo missing; fi
done

echo "== framebuffer PCD inside FD (1236x2750) =="
python3 - <<'EOF'
import struct
fd = open("Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd", "rb").read()
for v, name in ((1236, "width"), (2750, "height")):
    print(name, v, "occurrences:", fd.count(struct.pack("<I", v)))
EOF
echo "VERIFY_DONE"
