#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/integration-inspect.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== INFs to integrate =="
ls package/UniXNUPkg/Application/UniXNU/ package/UniXNUPkg/Driver/UniXNUDxe/ package/UniXNUPkg/Driver/UniXNURamDiskDxe/ drivers/DarwinBoot/ 2>&1 | head -40
echo
echo "== UniXNU.inf [Packages]/[LibraryClasses] =="
sed -n '1,80p' package/UniXNUPkg/Application/UniXNU/UniXNU.inf
echo
echo "== RamDiskDxe.inf =="
sed -n '1,60p' package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.inf
echo
echo "== DarwinBoot.inf =="
sed -n '1,60p' drivers/DarwinBoot/DarwinBoot.inf
echo
echo "== examples of an integrated dsc/fdf =="
find examples -maxdepth 3 | head -30
echo "INTEG_INSPECT_DONE"
