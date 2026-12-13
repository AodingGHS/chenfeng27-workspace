#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/nuget-dep2.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate
P=$(python -c "import edk2toolext,os;print(os.path.dirname(edk2toolext.__file__))")
sed -n '160,320p' "$P/environment/extdeptypes/nuget_dependency.py"
echo "== where is mu_nasm declared? =="
grep -rn "mu_nasm" --include="*.json" --include="*.yaml" --include="*.yml" . 2>/dev/null | grep -v "^./.venv" | head -10
echo "== extdep files at platform/conf =="
ls Conf 2>/dev/null
find . -maxdepth 3 -name "*extdep*" -not -path "./.venv/*" | head -20
