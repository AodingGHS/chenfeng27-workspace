#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/state.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
echo "== submodule file counts =="
for d in Binaries Common/Mu Common/Mu_OEM_Sample Mu_Basecore Silicium-ACPI Silicon/Silicium/OpensslPkg/Library/OpensslLib/openssl; do
  n=$(find "$d" -type f 2>/dev/null | wc -l)
  printf '%-62s %6s files\n' "$d" "$n"
done
echo "== sizes =="
du -sh Binaries Silicium-ACPI Common/Mu Mu_Basecore 2>/dev/null
du -sh . 2>/dev/null
echo "== peridot binary dir =="
ls Binaries/ | head -20
echo "== aarch64 gcc/clang toolchain sanity =="
clang --version | head -1
echo "== python in venv =="
.venv/bin/python -V
