#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/inspect-extdep3.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate
P=$(python -c "import edk2toolext,os;print(os.path.dirname(edk2toolext.__file__))")
echo "== files mentioning mu_nasm in venv =="
grep -rln "mu_nasm" "$P" 2>/dev/null | head
echo "== dirs under extdep Linux-x86 =="
find Mu_Basecore/BaseTools/Bin/Mu-Basetools_extdep/Linux-x86 -maxdepth 1 | head -20
echo "== any LocalNugetCache / extdep folders =="
find "$HOME" -maxdepth 3 -iname "*extdep*" -o -maxdepth 3 -iname "*nuget*" 2>/dev/null | head -20
echo "== python: find NugetDependency class =="
python - <<'EOF'
import glob, os
import edk2toolext
base = os.path.dirname(edk2toolext.__file__)
hits = []
for p in glob.glob(base + "/**/*.py", recursive=True):
    t = open(p, encoding="utf-8", errors="ignore").read()
    if "mu_nasm" in t or "nuget" in t.lower():
        hits.append(p)
print("\n".join(hits))
EOF
