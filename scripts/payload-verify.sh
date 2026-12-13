#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/payload-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

W="/mnt/e/新建文件夹 (2)"
cd "$HOME/mu-silicium" || exit 1

echo "== FAT type =="
minfo -i "$W/payload/payload.img" :: | grep -iE "fat|small|big|clusters" | head
echo "== config inside the payload =="
mtype -i "$W/payload/payload.img" ::/EFI/UniXNU/unixnu.toml | head -12
echo "== copy artifacts to out/ =="
cp "$W/payload/payload.img" "$W/out/chenfeng-payload.img"
cp Mu-chenfeng.img "$W/out/Mu-chenfeng-payload.img"
cp Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd "$W/out/SILICIUM_UEFI.fd"
ls -l "$W/out"
echo "PAYLOAD_VERIFY_DONE"
