#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/devicebuild.log" 2>&1
echo "at $(date -Iseconds)"
echo
echo "=== DeviceBuild.py ==="
cat "$S/mu/Platforms/Xiaomi/chenfengPkg/DeviceBuild.py"
echo
echo "=== the workspace paths it uses ==="
grep -n 'parents\|Path\|XNU\|package\|DarwinBoot' "$S/mu/Platforms/Xiaomi/chenfengPkg/DeviceBuild.py" | head -20
echo "DEVICEBUILD_DONE"
