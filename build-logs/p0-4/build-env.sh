#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/build-env.log" 2>&1
echo "build env at $(date -Iseconds)"
echo
echo "=== staging mu/Conf ==="
ls -la "$S/mu/Conf" 2>/dev/null
echo "--- target.txt"
cat "$S/mu/Conf/target.txt" 2>/dev/null | head -20
echo "--- any PACKAGES_PATH config"
grep -rn 'PACKAGES_PATH\|drivers/DarwinBoot\|UniXNU' "$S/mu/Conf"/* 2>/dev/null | head -10
echo
echo "=== build_uefi.py: where the PACKAGES_PATH comes from ==="
grep -n 'PACKAGES_PATH\|DarwinBoot\|package\|render_packages' "$S/mu/build_uefi.py" 2>/dev/null | head -20
echo
echo "=== the build log's PACKAGES_PATH line (staging run) ==="
grep -m1 'PACKAGES_PATH' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null | cut -c1-500
echo "BUILD_ENV_DONE"
