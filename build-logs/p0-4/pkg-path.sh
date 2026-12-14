#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/pkg-path.log" 2>&1
echo "pkg path at $(date -Iseconds)"
echo
echo "=== full PACKAGES_PATH (staging build) ==="
grep -m1 'PACKAGES_PATH' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" | sed 's/:/\n/g'
echo
echo "=== where do the last two entries come from? ==="
echo "--- grep in build_uefi.py for the path assembly"
grep -n -B 3 -A 10 'PACKAGES_PATH\|packages_path\|render_packages' "$S/mu/build_uefi.py" | head -50
echo
echo "=== the chenfeng.dsc [Packages] ==="
grep -n -A 10 '\[Packages\]' "$S/mu/Platforms/Xiaomi/chenfengPkg/chenfeng.dsc" | head -15
echo
echo "=== the workspace grep: who hardcodes UniXNU/drivers/DarwinBoot ==="
grep -rn 'UniXNU/drivers/DarwinBoot\|UniXNU/package' "$S/mu" --include='*.py' --include='*.dsc' --include='*.fdf' --include='*.txt' --include='*.sh' 2>/dev/null | grep -v '/Build/' | head -10
echo "PKG_PATH_DONE"
