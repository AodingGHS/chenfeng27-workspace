#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/stage-a-collect.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

SRC="$HOME/mu-silicium"
DST="/mnt/e/新建文件夹 (2)"
OUT="$DST/out"
mkdir -p "$OUT"
cp "$SRC/Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd" "$OUT/SILICIUM_UEFI.fd"
cp "$SRC/Mu-chenfeng.img" "$OUT/Mu-chenfeng.img"
cp "$SRC/Build/chenfengPkg/chenfeng-kernel" "$OUT/chenfeng-kernel"
cp "$SRC/Build/chenfengPkg/RELEASE_CLANGPDB/BUILD_REPORT.TXT" "$OUT/BUILD_REPORT.TXT"

# refresh the package snapshot
PKG="$DST/chenfeng-mu"
rm -rf "$PKG"
mkdir -p "$PKG/Platforms/Xiaomi" "$PKG/Resources/Configs"
cp -r "$SRC/Platforms/Xiaomi/chenfengPkg" "$PKG/Platforms/Xiaomi/"
rm -rf "$PKG/Platforms/Xiaomi/chenfengPkg/__pycache__"
cp "$SRC/Resources/Configs/chenfeng.toml" "$PKG/Resources/Configs/"

echo "== out =="
ls -l "$OUT"
echo "== boot img header =="
python3 - <<'EOF'
import struct
b = open("/mnt/e/新建文件夹 (2)/out/Mu-chenfeng.img", "rb").read()
print("size", len(b), "magic", b[:8])
ks, rs, ov, hs = struct.unpack_from("<IIII", b, 8)
print("kernel_size", ks, "ramdisk_size", rs, "header_size", hs)
print("kernel head", b[4096:4104])
EOF
echo "== dsc/fdf integration state =="
grep -c "UniXNU" "$SRC/Platforms/Xiaomi/chenfengPkg/chenfeng.dsc" "$SRC/Platforms/Xiaomi/chenfengPkg/chenfeng.fdf"
echo "STAGE_A_COLLECT_DONE"
