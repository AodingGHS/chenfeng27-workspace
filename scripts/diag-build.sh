#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/diag-build.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

W="/mnt/e/新建文件夹 (2)"
SRC="$HOME/mu-silicium/Platforms/Xiaomi/chenfengPkg"
mkdir -p "$SRC/Diag"
cp "$W/chenfeng-mu/Platforms/Xiaomi/chenfengPkg/Diag/ChenfengDiagDxe.c" "$SRC/Diag/"
cp "$W/chenfeng-mu/Platforms/Xiaomi/chenfengPkg/Diag/ChenfengDiagDxe.inf" "$SRC/Diag/"

cd "$SRC" || exit 1
python3 - <<'EOF'
import io
# 1) DSC
p = "chenfeng.dsc"
s = open(p, encoding="utf-8").read()
if "ChenfengDiagDxe.inf" not in s:
    s = s.rstrip("\n") + "\n  chenfengPkg/Diag/ChenfengDiagDxe.inf\n"
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("dsc: diag added")
else:
    print("dsc: diag already present")

# 2) FDF：放在 UniXNU 之前，早点跑
p = "chenfeng.fdf"
s = open(p, encoding="utf-8").read()
if "ChenfengDiagDxe.inf" not in s:
    anchor = "  # UniXNU boot manager\n"
    s = s.replace(anchor, "  # chenfeng diagnostic (screen dump of x0 / initrd)\n  INF chenfengPkg/Diag/ChenfengDiagDxe.inf\n\n" + anchor, 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("fdf: diag added")
else:
    print("fdf: diag already present")
EOF

echo "== build RELEASE =="
cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate
python3 build_uefi.py -d chenfeng 2>&1 | tail -25
echo "rc=${PIPESTATUS[0]}"
ls -l Mu-chenfeng.img Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd
echo "DIAG_BUILD_DONE"
