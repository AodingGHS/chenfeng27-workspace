#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/stuart-help.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1
cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate
python3 Platforms/Xiaomi/chenfengPkg/DeviceBuild.py --help 2>&1 | head -60
echo "=== build help ==="
python3 -c "
from edk2toolext.invocables.edk2_platform_build import Edk2PlatformBuild
import sys
sys.argv=['stuart']
" 2>&1 | head -5
stuart_build --help 2>&1 | grep -i -E "ext|dep" | head -10
