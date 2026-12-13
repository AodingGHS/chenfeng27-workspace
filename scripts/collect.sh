#!/usr/bin/env bash
export LANG=C.UTF-8
set -e
SRC="$HOME/mu-silicium"
DST="/mnt/e/新建文件夹 (2)"
OUT="$DST/out"
mkdir -p "$OUT"
cp "$SRC/Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd" "$OUT/"
cp "$SRC/Mu-chenfeng.img" "$OUT/"
cp "$SRC/BootShim/BootShim.bin" "$OUT/"
cp "$SRC/Build/chenfengPkg/chenfeng-kernel" "$OUT/"
cp "$SRC/Build/chenfengPkg/RELEASE_CLANGPDB/BUILD_REPORT.TXT" "$OUT/"
cp "$SRC/Build/chenfengPkg/RELEASE_CLANGPDB/FV/FVMAIN.Fv.map" "$OUT/" 2>/dev/null || true
# refresh the package snapshot in the workspace
PKG="$DST/chenfeng-mu"
rm -rf "$PKG"
mkdir -p "$PKG/Platforms/Xiaomi" "$PKG/Resources/Configs"
cp -r "$SRC/Platforms/Xiaomi/chenfengPkg" "$PKG/Platforms/Xiaomi/"
rm -rf "$PKG/Platforms/Xiaomi/chenfengPkg/__pycache__"
cp "$SRC/Resources/Configs/chenfeng.toml" "$PKG/Resources/Configs/"
cp "$SRC/pip-requirements.txt" "$PKG/pip-requirements.txt.reference"
ls -la "$OUT"
find "$PKG" -type f | sed "s|$DST/||" | sort
