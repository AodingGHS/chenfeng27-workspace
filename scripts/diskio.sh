#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/diskio.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/mu-silicium" || exit 1
echo "== who already includes DiskIoDxe / Fat =="
grep -rn "DiskIoDxe\|EnhancedFatDxe" Silicon/Qualcomm/QcomPkg/Extra.fdf.inc Silicon/Silicium/SiliciumPkg/Common.fdf.inc Platforms/Xiaomi/chenfengPkg/Include/*.inc 2>/dev/null | head -10
echo "== drop DiskIoDxe from our dsc/fdf (already provided) =="
cd Platforms/Xiaomi/chenfengPkg || exit 1
python3 - <<'EOF'
import re
for p, pat in (("chenfeng.dsc", "  MdeModulePkg/Universal/Disk/DiskIoDxe/DiskIoDxe.inf\n"),
               ("chenfeng.fdf", "  INF MdeModulePkg/Universal/Disk/DiskIoDxe/DiskIoDxe.inf\n")):
    s = open(p, encoding="utf-8").read()
    if pat in s:
        s = s.replace(pat, "")
        open(p, "w", encoding="utf-8", newline="\n").write(s)
        print("removed from", p)
    else:
        print("not present in", p)
EOF
grep -n "DiskIoDxe\|EnhancedFatDxe\|UniXNU" chenfeng.fdf | head -12
echo "DISKIO_DONE"
