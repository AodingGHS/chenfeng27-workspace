#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/inspect-extdep2.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate
P=$(python -c "import edk2toolext,os;print(os.path.dirname(edk2toolext.__file__))")
echo "== extdeps dir =="
ls "$P/environment/extdeps"
echo "== grep nasm/nuget references =="
grep -rn "mu_nasm\|nuget" "$P/environment/extdeps" | head -20
echo "== state file =="
cat Mu_Basecore/BaseTools/Bin/Mu-Basetools_extdep/extdep_state.yaml 2>/dev/null
echo "== nasm config json =="
cat Mu_Basecore/BaseTools/NugetPublishing/Mu-Nasm.config.json
echo "== Linux-x86 contents =="
find Mu_Basecore/BaseTools/Bin/Mu-Basetools_extdep/Linux-x86 -maxdepth 2 | head -20
