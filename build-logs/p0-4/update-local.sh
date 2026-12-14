#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/update-local.log" 2>&1
echo "at $(date -Iseconds)"
echo
echo "=== build_uefi.py update_local_repo (lines 160-230) ==="
sed -n '160,235p' "$S/mu/build_uefi.py"
echo
echo "=== how the env reaches the build (grep env/UNIXNU_REPO) ==="
grep -n 'UNIXNU_REPO\|os.environ\|shell_environment\|RunCmd\|stuart' "$S/mu/build_uefi.py" | head -20
echo
echo "=== is the build using the staging or ~/UniXNU? check the build log tail ==="
grep -n 'UniXNU/drivers\|p04diag/drivers' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" | head -5
echo "UPDATE_LOCAL_DONE"
