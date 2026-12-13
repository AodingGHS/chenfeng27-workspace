#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/stage-a-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate

echo "== FD size =="
ls -l Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd
echo "== UniXNU modules in the FV (uncompressed FVMAIN) =="
ls Build/chenfengPkg/RELEASE_CLANGPDB/FV/Ffs | grep -i -E "unixnu|darwinboot" 
echo "== FVMAIN / COMPACT sizes =="
ls -l Build/chenfengPkg/RELEASE_CLANGPDB/FV/FVMAIN.Fv Build/chenfengPkg/RELEASE_CLANGPDB/FV/FVMAIN_COMPACT.Fv
echo "== strings: menu / version markers =="
python3 - <<'EOF'
fv = open("Build/chenfengPkg/RELEASE_CLANGPDB/FV/FVMAIN.Fv", "rb").read()
for s in ("UNIXNU", "UniXNU", "DARWINBOOT", "unixnu.toml", "Civi 4 Pro"):
    print(f"{s:14} ascii={fv.count(s.encode()):4} utf16={fv.count(s.encode('utf-16-le')):4}")
EOF
echo "STAGE_A_VERIFY_DONE"
