#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/chenfeng-verify-images.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
echo "== payload volume =="
MTOOLS_SKIP_CHECK=1 mdir -i "$PL" -/ :: | head -25
echo
echo "== kernel inside the payload =="
rm -f /tmp/verify-k.macho /tmp/verify-k.adt
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/verify-k.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho.adt /tmp/verify-k.adt
ls -l /tmp/verify-k.macho /tmp/verify-k.adt
sha256sum /tmp/verify-k.macho | cut -c1-32
echo
echo "== vendor_boot header =="
python3 - <<'EOF'
import struct, pathlib
p = pathlib.Path("/mnt/e/新建文件夹 (2)/out/vendor_boot-chenfeng-xnu.img")
b = p.read_bytes()[:4096]
print("magic", b[:8], "version", struct.unpack_from("<I", b, 8)[0])
print("page size", struct.unpack_from("<I", b, 12)[0])
print("kernel_addr", hex(struct.unpack_from("<Q", b, 24)[0]))
print("ramdisk_addr", hex(struct.unpack_from("<Q", b, 32)[0]))
print("tags_addr", hex(struct.unpack_from("<Q", b, 40)[0]))
EOF
echo "CHENFENG_VERIFY_IMAGES_DONE"
