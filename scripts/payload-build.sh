#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/payload-build.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

W="/mnt/e/新建文件夹 (2)"
cd "$HOME/mu-silicium" || exit 1

echo "== 1. build a FAT16 payload volume =="
rm -f "$W/payload/payload.img"
dd if=/dev/zero of="$W/payload/payload.img" bs=1024 count=8192 status=none
mformat -i "$W/payload/payload.img" -h 64 -s 32 -v UNIXNURD ::
echo "-- minfo --"
minfo -i "$W/payload/payload.img" :: | grep -iE "size|fat|cluster|sector" | head -8

echo "== 2. put the config on it =="
mmd -i "$W/payload/payload.img" ::/EFI ::/EFI/UniXNU
mcopy -i "$W/payload/payload.img" "$W/payload/unixnu.toml" ::/EFI/UniXNU/unixnu.toml
echo "-- listing --"
mdir -i "$W/payload/payload.img" -/ :: | head -12

echo "== 3. use it as the boot image ramdisk =="
if [ ! -f Resources/ramdisk.empty ]; then cp Resources/ramdisk Resources/ramdisk.empty; fi
cp "$W/payload/payload.img" Resources/ramdisk
ls -l Resources/ramdisk Resources/ramdisk.empty

echo "== 4. repack boot image =="
. .venv/bin/activate
python3 build_uefi.py -d chenfeng 2>&1 | tail -6
echo "rc=${PIPESTATUS[0]}"
ls -l Mu-chenfeng.img

echo "== 5. header check =="
python3 - <<'EOF'
import struct
b = open("Mu-chenfeng.img", "rb").read()
ks, rs, ov, hs = struct.unpack_from("<IIII", b, 8)
print("file", len(b), "kernel_size", ks, "ramdisk_size", rs, "header_size", hs)
page = 4096
off_ram = page + ((ks + page - 1)//page)*page
print("ramdisk at", off_ram, "first bytes", b[off_ram:off_ram+16].hex())
EOF
echo "PAYLOAD_BUILD_DONE"
