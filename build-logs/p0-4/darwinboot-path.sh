#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/darwinboot-path.log" 2>&1
echo "at $(date -Iseconds)"
echo
echo "=== who mentions DarwinBoot outside Build (excluding our own package) ==="
grep -rln 'DarwinBoot' "$S" 2>/dev/null | grep -v '/Build/' | grep -v 'package/UniXNUPkg' | head -20
echo
echo "=== build_uefi.py: the package path render ==="
grep -n 'render_packages\|packages\|PACKAGES\|UniXNU_REPO\|repo\|parents\[' "$S/mu/build_uefi.py" | head -30
echo
echo "=== the venv / stuart config for PACKAGES_PATH ==="
ls "$HOME/mu-silicium/.venv/bin/" 2>/dev/null | head -5
grep -rn 'PACKAGES_PATH' "$HOME/mu-silicium/.venv/bin/"* 2>/dev/null | head -3
echo
echo "=== the environment at build (from the build log's env dump?) ==="
grep -n 'WORKSPACE\|PACKAGES_PATH\|EDK_TOOLS' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" | head -5
echo "DARWINBOOT_PATH_DONE"
