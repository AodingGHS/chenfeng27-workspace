#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/add-lib.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/mu-silicium/Platforms/Xiaomi/chenfengPkg" || exit 1
python3 - <<'EOF'
p = "chenfeng.dsc"
s = open(p, encoding="utf-8").read()
old = "  FdtLib|MdePkg/Library/BaseFdtLib/BaseFdtLib.inf\n"
new = old + "  UniXNULib|UniXNUPkg/Library/UniXNULib/UniXNULib.inf\n"
if "UniXNULib|" in s:
    print("already mapped")
elif old in s:
    s = s.replace(old, new, 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("UniXNULib mapped")
else:
    print("anchor missing")
EOF
grep -n -A6 "UniXNU shared libraries" chenfeng.dsc
echo "ADD_LIB_DONE"
