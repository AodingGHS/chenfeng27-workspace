#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/payload-build16.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

W="/mnt/e/新建文件夹 (2)"
cd "$HOME/mu-silicium" || exit 1

echo "== 16 MiB payload, FAT16 =="
rm -f "$W/payload/payload.img"
dd if=/dev/zero of="$W/payload/payload.img" bs=1024 count=16384 status=none
mformat -i "$W/payload/payload.img" -h 64 -s 32 -v UNIXNURD ::
minfo -i "$W/payload/payload.img" :: | grep -iE "disk type|small|big|cluster size|sectors per fat"
mmd -i "$W/payload/payload.img" ::/EFI ::/EFI/UniXNU
mcopy -i "$W/payload/payload.img" "$W/payload/unixnu.toml" ::/EFI/UniXNU/unixnu.toml
mtype -i "$W/payload/payload.img" ::/EFI/UniXNU/unixnu.toml | head -3

echo "== repack =="
cp "$W/payload/payload.img" Resources/ramdisk
. .venv/bin/activate
python3 build_uefi.py -d chenfeng 2>&1 | tail -3
ls -l Mu-chenfeng.img
python3 - <<'EOF'
import struct
b = open("Mu-chenfeng.img", "rb").read()
ks, rs, ov, hs = struct.unpack_from("<IIII", b, 8)
print("file", len(b), "kernel", ks, "ramdisk", rs)
EOF
cp "$W/payload/payload.img" "$W/out/chenfeng-payload.img"
cp Mu-chenfeng.img "$W/out/Mu-chenfeng-payload.img"
ls -l "$W/out/Mu-chenfeng-payload.img" "$W/out/chenfeng-payload.img"
echo "PAYLOAD16_DONE"
