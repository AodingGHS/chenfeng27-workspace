#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/nojump-test.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" /tmp/DarwinBoot.c.crumb

python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "DARWINBOOT_NOJUMP" in s:
    print("already patched")
    raise SystemExit(0)
for call in (
    "        DarwinEnter (ArgsAddress, Address + Kernel.Entry - Kernel.Base, Address, WindowSize, Video[0], Video[2] * Video[4]);",
    "      DarwinEnter (ArgsAddress, Address + Kernel.Entry - Kernel.Base, Address, HeadSize, Video[0], Video[2] * Video[4]);",
):
    if call not in s:
        raise SystemExit("call site missing")
    s = s.replace(call, "      /* DARWINBOOT_NOJUMP: hold here instead of jumping */\n      CpuDeadLoop ();", 1)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("DarwinEnter replaced by CpuDeadLoop at both sites")
PYEOF
grep -n "DARWINBOOT_NOJUMP" "$F" | head -4

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate 2>/dev/null
python3 build_uefi.py -d chenfeng 2>&1 | tail -3
cp -f Mu-chenfeng.img "$W/out/Mu-chenfeng-nojump.img"
sha256sum "$W/out/Mu-chenfeng-nojump.img"
echo "NOJUMP_TEST_DONE $(date)"
