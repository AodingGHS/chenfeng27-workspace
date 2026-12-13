#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/drivers/ArmCpu/ArmCpu.cpp"
echo "== before =="
grep -n "arm64_platform_sleep_hook" "$F" | head

python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old = 'extern "C" void (*arm64_platform_sleep_hook) (boolean_t) __attribute__((weak_import));'
new = ('// A weak import of a data symbol needs Apple\'s linker to stay undefined; the\n'
       '// cctools-port ld64 used on Linux rejects it, so define the cell here. ArmCpu\n'
       '// installs its own hook below when the platform leaves it empty.\n'
       'extern "C" void (*arm64_platform_sleep_hook) (boolean_t) = 0;')
if "weak_import" in s and "arm64_platform_sleep_hook" in s:
    s = s.replace(old, new, 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("patched: weak_import -> definition")
else:
    print("pattern not found (already patched?)")
PYEOF

echo "== after =="
grep -n -B3 "arm64_platform_sleep_hook) (boolean_t)" "$F" | head -12

echo "== rebuild $(date) =="
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
time ./unixnu build kernel -D "$HOME/UniXNU-chenfeng" -j 16 2>&1 | tail -35
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/" 2>/dev/null
echo "ARMCPU_PATCH_DONE $(date)"
