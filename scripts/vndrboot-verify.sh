#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/vndrboot-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

W="/mnt/e/新建文件夹 (2)"
PY=$(command -v python3)
"$PY" - <<EOF
import struct, pathlib
p = pathlib.Path(r"$W/out/vendor_boot-chenfeng.img")
b = p.read_bytes()
hv, page = struct.unpack_from("<II", b, 8)
kernel_addr, ramdisk_addr, ramdisk_size = struct.unpack_from("<III", b, 16)
header_size, dtb_size = struct.unpack_from("<II", b, 2096)
dtb_addr, = struct.unpack_from("<Q", b, 2104)
ram_off = page
dtb_off = ram_off + ((ramdisk_size + page - 1)//page)*page
print("magic       ", b[:8])
print("header_ver  ", hv, "page", page)
print("ramdisk     ", "size", ramdisk_size, hex(ramdisk_size), "addr", hex(ramdisk_addr))
print("ramdisk head", b[ram_off:ram_off+16].hex(), "<- 期望 eb3c904d53444f53")
print("dtb         ", "off", hex(dtb_off), "size", dtb_size, "head", b[dtb_off:dtb_off+8].hex())
print("footer AVBf?", b[-64:-60] == b"AVBf")
print("payload size ", len(b))
# ramdisk 与源文件逐字节比对
src = pathlib.Path(r"$W/out/chenfeng-payload.img").read_bytes()
print("ramdisk == chenfeng-payload.img:", b[ram_off:ram_off+len(src)] == src)
EOF

echo "== rebuild boot.img with an empty ramdisk (payload now comes from vendor_boot) =="
cd "$HOME/mu-silicium" || exit 1
cp Resources/ramdisk.empty Resources/ramdisk
. .venv/bin/activate
python3 build_uefi.py -d chenfeng 2>&1 | tail -5
ls -l Mu-chenfeng.img
cp Mu-chenfeng.img "$W/out/Mu-chenfeng-diag.img"
echo "VNDRBOOT_VERIFY_DONE"
