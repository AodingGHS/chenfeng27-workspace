#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/inspect-extdep.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate
P=$(python -c "import edk2toolext,os;print(os.path.dirname(edk2toolext.__file__))")
echo "extensions at $P"
echo "== nuget dep source =="
sed -n '1,200p' "$P/environment/extdeps/nuget_dependency.py"
echo "== mu_basetools / extdep json listing =="
ls Mu_Basecore/BaseTools/Bin/Mu-Basetools_extdep 2>/dev/null | head
grep -rln "mu_nasm" Mu_Basecore/BaseTools --include=*.json 2>/dev/null | head -5
