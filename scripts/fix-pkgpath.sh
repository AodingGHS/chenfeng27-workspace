#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/fix-pkgpath.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/mu-silicium/Platforms/Xiaomi/chenfengPkg" || exit 1
python3 - <<'EOF'
p = "DeviceBuild.py"
s = open(p, encoding="utf-8").read()
old = '"Silicium-ACPI/Silicon/Qualcomm"\n        # UniXNU:'
new = '"Silicium-ACPI/Silicon/Qualcomm",\n        # UniXNU:'
if old in s:
    s = s.replace(old, new, 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("comma fixed")
else:
    print("pattern not found")
EOF
echo "== syntax check =="
python3 -m py_compile DeviceBuild.py && echo "py_compile OK"
echo "== packages =="
sed -n '30,48p' DeviceBuild.py
echo "FIX_DONE"
