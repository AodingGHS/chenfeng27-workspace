#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/reference-configs.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== reference configs shipped with UniXNU =="
ls Resources/Configs 2>/dev/null | head -20
echo
echo "== does a qemu/virt device config exist? =="
grep -rn "virt\|qemu" devices.toml 2>/dev/null | head -10
ls Resources/Configs | grep -i -E "qemu|virt|armvirt" || echo "no qemu config"
echo
echo "== crypto/random-related config keys in the schema =="
grep -rn "CONFIG_XNU_" Resources/Schemas/*.json 2>/dev/null | grep -i -E "crypto|random|entropy|post" | head -20
echo
echo "== our defconfig crypto lines =="
grep -n -i "crypto\|random\|entropy" "$HOME/UniXNU-chenfeng/configs/chenfeng_defconfig"
echo "REFERENCE_CONFIGS_DONE"
