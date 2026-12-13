#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/nuget-dep.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate
P=$(python -c "import edk2toolext,os;print(os.path.dirname(edk2toolext.__file__))")
sed -n '1,160p' "$P/environment/extdeptypes/nuget_dependency.py"
