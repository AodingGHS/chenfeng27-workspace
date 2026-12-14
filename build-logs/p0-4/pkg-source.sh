#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/pkg-source.log" 2>&1
echo "pkg source at $(date -Iseconds)"
echo
echo "=== who mentions /home/sx/UniXNU (excluding Build) ==="
grep -rln '/home/sx/UniXNU' "$S" 2>/dev/null | grep -v '/Build/' | head -15
echo
echo "=== build_uefi.py: the environment assembly ==="
sed -n '380,470p' "$S/mu/build_uefi.py"
echo
echo "=== the env at build time (PACKAGES_PATH?) ==="
env | grep -i 'packages\|workspace\|edk' | head -10
echo
echo "=== is there a BuildEnv.sh or setup that fixes the paths? ==="
grep -rn 'UniXNU' "$S/mu/build_uefi.py" 2>/dev/null | head -10
echo "PKG_SOURCE_DONE"
