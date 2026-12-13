#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/diag-build2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

W="/mnt/e/新建文件夹 (2)"
INF="$W/chenfeng-mu/Platforms/Xiaomi/chenfengPkg/Diag/ChenfengDiagDxe.inf"
python3 - "$INF" <<'EOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "[Depex]" not in s:
    s = s.rstrip("\n") + "\n\n[Depex]\n  TRUE\n"
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("depex added to workspace INF")
else:
    print("depex already there")
EOF
cp "$INF" "$HOME/mu-silicium/Platforms/Xiaomi/chenfengPkg/Diag/ChenfengDiagDxe.inf"

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate
python3 build_uefi.py -d chenfeng 2>&1 | tail -20
echo "rc=${PIPESTATUS[0]}"
ls -l Mu-chenfeng.img Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd 2>&1
echo "DIAG_BUILD2_DONE"
