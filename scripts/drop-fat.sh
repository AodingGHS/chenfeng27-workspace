#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/drop-fat.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/mu-silicium/Platforms/Xiaomi/chenfengPkg" || exit 1
python3 - <<'EOF'
p = "chenfeng.fdf"
s = open(p, encoding="utf-8").read()
pat = "  INF FatPkg/EnhancedFatDxe/Fat.inf\n"
if pat in s:
    s = s.replace(pat, "")
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("removed Fat from fdf (already in DXE.inc)")
else:
    print("Fat line not present")
EOF
grep -n -A6 "UniXNU boot manager" chenfeng.fdf
echo "DROP_FAT_DONE"
