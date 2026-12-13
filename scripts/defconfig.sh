#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/defconfig.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== where defconfig is read =="
grep -rn "defconfig" scripts/unixnu/*.py | head -20
echo
echo "== configs/ in device repos =="
ls -d "$HOME/UniXNU-peridot/configs" "$HOME/UniXNU-chenfeng/configs" 2>/dev/null || echo "none"
find "$HOME/UniXNU-peridot" -name "*_defconfig" | head
echo
echo "== examples/device contents =="
find examples/device -type f | head -20
echo "DEFCONFIG_DONE"
