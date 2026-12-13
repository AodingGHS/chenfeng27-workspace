#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/gen-pkg.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
python3 "/mnt/e/新建文件夹 (2)/scripts/gen_chenfeng_pkg.py" "$HOME/mu-silicium"
echo "rc=$?"
echo "== tree =="
find Platforms/Xiaomi/chenfengPkg -type f | sort
echo "== leftovers of peridot (should only be Binaries/peridot + ACPI TODO) =="
grep -rn "peridot" Platforms/Xiaomi/chenfengPkg | head -20
echo "== dsc key lines =="
grep -n "PLATFORM_NAME\|PLATFORM_GUID\|OUTPUT_DIRECTORY\|FLASH_DEFINITION\|SOC_TYPE\|PcdFrameBuffer\|PcdSmbios\|AcpiTables" Platforms/Xiaomi/chenfengPkg/chenfeng.dsc
echo "== toml =="
cat Resources/Configs/chenfeng.toml
echo "GEN_DONE"
