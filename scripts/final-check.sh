#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/final-check.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate
python3 - <<'EOF'
import gzip, struct
img = open("Mu-chenfeng.img", "rb").read()
kernel_size, ramdisk_size = struct.unpack_from("<II", img, 8)
kernel = img[4096:4096 + kernel_size]
raw = gzip.decompress(kernel)
print("kernel段 gzip 解压后:", len(raw), "字节")
print("前 112 字节 = BootShim:", raw[:112] == open("BootShim/BootShim.bin", "rb").read())
fd = open("Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd", "rb").read()
print("其后 = SILICIUM_UEFI.fd:", raw[112:] == fd, f"(len {len(raw)-112})")
EOF
echo "FINAL_CHECK_DONE"
