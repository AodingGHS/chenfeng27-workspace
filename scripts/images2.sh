#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/images2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
DEV="$HOME/UniXNU-chenfeng"

echo "===== boot image, no ramdisk $(date) ====="
./unixnu bootimg -D "$DEV" --uefi "$HOME/mu-silicium" --ramdisk none \
  --dtb "$W/out/chenfeng-firmware.dtb" -o "$W/out/Mu-chenfeng-xnu.img" 2>&1 | tail -15
echo "BOOTIMG_RC=${PIPESTATUS[0]}"
ls -l "$W/out/Mu-chenfeng-xnu.img" 2>/dev/null

echo "===== vendor_boot with the 64 MiB payload, relocated to 0x2000000 ====="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" \
  --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-xnu.img" 2>&1 | tail -15
echo "VNDRBOOT_RC=${PIPESTATUS[0]}"
ls -l "$W/out/vendor_boot-chenfeng-xnu.img" 2>/dev/null

echo "===== headers ====="
python3 - <<'EOF'
import struct, pathlib
for name in ("Mu-chenfeng-xnu.img", "vendor_boot-chenfeng-xnu.img"):
    p = pathlib.Path("/mnt/e/新建文件夹 (2)/out") / name
    if not p.is_file():
        print(name, "MISSING")
        continue
    b = p.read_bytes()
    print(f"--- {name}: {len(b)} bytes, magic {b[:8]}")
    if b[:8] == b"VNDRBOOT":
        hv, page = struct.unpack_from("<II", b, 8)
        raddr, rsize = struct.unpack_from("<II", b, 20)
        dsize = struct.unpack_from("<I", b, 2100)[0]
        daddr = struct.unpack_from("<Q", b, 2104)[0]
        print(f"    header v{hv} page {page} ramdisk {rsize} @ {raddr:#x} dtb {dsize} @ {daddr:#x}")
        ram = b[page:page+rsize]
        print("    ramdisk head", ram[:8].hex(), "fat?" , ram[:2] in (b"\xeb\x3c", b"\xe9", b"\xeb\x76"))
        dtb_off = page + ((rsize + page - 1)//page)*page
        print("    dtb at image offset", hex(dtb_off), "head", b[dtb_off:dtb_off+4].hex())
        print("    AVBf footer:", b[-64:-60] == b"AVBf")
    else:
        ks, rs = struct.unpack_from("<II", b, 8)
        hv = struct.unpack_from("<I", b, 40)[0]
        print(f"    header v{hv} kernel {ks} ramdisk {rs}")
EOF
echo "IMAGES2_DONE $(date)"
