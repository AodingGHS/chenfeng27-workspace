#!/usr/bin/env bash
export LANG=C.UTF-8
set -e
SRC="$HOME/mu-silicium"
DST="/mnt/e/新建文件夹 (2)/chenfeng-mu"
rm -rf "$DST"
mkdir -p "$DST/Platforms/Xiaomi" "$DST/Resources/Configs"
cp -r "$SRC/Platforms/Xiaomi/chenfengPkg" "$DST/Platforms/Xiaomi/"
cp "$SRC/Resources/Configs/chenfeng.toml" "$DST/Resources/Configs/"
find "$DST" -type f | sed "s|$DST/||" | sort
