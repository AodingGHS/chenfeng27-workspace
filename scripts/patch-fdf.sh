#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/patch-fdf.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium/Platforms/Xiaomi/chenfengPkg" || exit 1
python3 - <<'EOF'
p = "chenfeng.fdf"
s = open(p, encoding="utf-8").read()
old = "INF RuleOverride = ACPITABLE chenfeng/AcpiTables.inf"
new = "INF RuleOverride = ACPITABLE peridot/AcpiTables.inf   # TODO: 换成 chenfeng 的 ACPI 平台包"
if old in s:
    s = s.replace(old, new)
    open(p, "w", encoding="utf-8").write(s)
    print("patched")
else:
    print("pattern not found; current lines:")
EOF
grep -n "AcpiTables" chenfeng.fdf
sed -i 's|^  #\n||' chenfeng.dsc 2>/dev/null || true
python3 - <<'EOF'
p = "chenfeng.dsc"
s = open(p, encoding="utf-8").read()
old = "  #\n  # 0 = SM8635\n  # 1 = SM7675\n  #\n  SOC_TYPE                       = 0 \n"
new = "  #\n  # 0 = SM8635 (chenfeng / peridot)\n  # 1 = SM7675\n  #\n  SOC_TYPE                       = 0\n"
if old in s:
    s = s.replace(old, new)
    open(p, "w", encoding="utf-8").write(s)
    print("dsc SOC_TYPE comment patched")
else:
    print("SOC_TYPE block not matched")
EOF
grep -n -A2 "SM8635" chenfeng.dsc | head -8
