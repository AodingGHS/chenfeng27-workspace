#!/usr/bin/env bash
# Build a clean Mu firmware boot image for the first-screen (no diagnostic staging):
# normal menu, DarwinBoot, UniXNURamDiskDxe, GOP. Mirrors build-memory-review.sh minus the MR patch.
set -euo pipefail
export LANG=C.UTF-8
w="/mnt/e/新建文件夹 (2)"
l="$w/build-logs/chenfeng-firstboot"
mkdir -p "$l" "$HOME/chenfeng-local"
exec >"$l/build.log" 2>&1
export UNIXNU_REPO="$(mktemp -d "$HOME/chenfeng-local/firstboot.XXXXXXXX")"
echo "$UNIXNU_REPO"
mkdir -p "$UNIXNU_REPO/drivers/DarwinBoot" "$UNIXNU_REPO/mu"
cp -r "$HOME/UniXNU/package" "$UNIXNU_REPO/package"
# DarwinBoot source, unmodified (no MR diagnostic).
cp -r "$w/chenfeng-handoff/DarwinBootPkg" "$UNIXNU_REPO/drivers/DarwinBoot/"
tar -C "$HOME/mu-silicium" --exclude=.git --exclude=./Build --exclude=./.venv --exclude=./Conf/.cache -cf - . | tar -C "$UNIXNU_REPO/mu" -xf -
cd "$UNIXNU_REPO/mu"
mkdir -p Build
cmp "$w/chenfeng-mu/Platforms/Xiaomi/chenfengPkg/Library/MemoryMapLib/MemoryMapLib.c" Platforms/Xiaomi/chenfengPkg/Library/MemoryMapLib/MemoryMapLib.c
. "$HOME/mu-silicium/.venv/bin/activate"
touch "$UNIXNU_REPO/start"
python3 build_uefi.py -d chenfeng
test Mu-chenfeng.img -nt "$UNIXNU_REPO/start"
efi=Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/DarwinBoot.efi
cp "$efi" "$l/DarwinBoot.efi"
cp Mu-chenfeng.img "$w/out/Mu-chenfeng-firstboot.img"
sha256sum "$efi" "$w/out/Mu-chenfeng-firstboot.img"
echo "FIRSTBOOT_UEFI_BUILD_DONE"
