#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/diag-build3.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

W="/mnt/e/新建文件夹 (2)"
cp "$W/chenfeng-mu/Platforms/Xiaomi/chenfengPkg/Diag/ChenfengDiagDxe.c" "$HOME/mu-silicium/Platforms/Xiaomi/chenfengPkg/Diag/"

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate
python3 build_uefi.py -d chenfeng 2>&1 | tail -8
echo "rc=${PIPESTATUS[0]}"
cp Mu-chenfeng.img "$W/out/Mu-chenfeng-diag.img"
cp Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd "$W/out/SILICIUM_UEFI_diag.fd"
ls -l "$W/out/Mu-chenfeng-diag.img"
echo "DIAG_BUILD3_DONE"
