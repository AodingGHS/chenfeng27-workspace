#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-fix2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/chenfeng-local/drivers/ArmCpu/ArmCpu.cpp"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old = "    if (sleep == 1 && &arm64_platform_sleep_hook && !skipGic && psciConduit (&gSleepHvc)) {"
new = ("    // The hook cell is defined in this build (the weak import is not usable with\n"
       "    // cctools-port ld64), so only the platform's own decision is left to check.\n"
       "    if (sleep == 1 && !skipGic && psciConduit (&gSleepHvc)) {")
if old in s:
    s = s.replace(old, new, 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("condition patched")
else:
    print("condition already patched or not found")
PYEOF
grep -n "sleep == 1" "$F" | head -3

echo "== rebuild $(date) =="
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
time ./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -40
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/" 2>/dev/null
echo "ARMCPU_FIX2_DONE $(date)"
