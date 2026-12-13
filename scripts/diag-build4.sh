#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/diag-build4.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

W="/mnt/e/新建文件夹 (2)"
D="$HOME/mu-silicium/Platforms/Xiaomi/chenfengPkg/Diag"
mkdir -p "$D"
cp "$W/chenfeng-mu/Platforms/Xiaomi/chenfengPkg/Diag/ChenfengDiagDxe.c" "$D/"
cp "$W/chenfeng-mu/Platforms/Xiaomi/chenfengPkg/Diag/ChenfengDiagDxe.inf" "$D/"

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate
python3 build_uefi.py -d chenfeng 2>&1 | tail -12
echo "rc=${PIPESTATUS[0]}"
ls -l Mu-chenfeng.img 2>&1
cp Mu-chenfeng.img "$W/out/Mu-chenfeng-diag.img" 2>/dev/null
cp Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd "$W/out/SILICIUM_UEFI_diag.fd" 2>/dev/null
ls -l "$W/out/Mu-chenfeng-diag.img"
echo "DIAG_BUILD4_DONE"
