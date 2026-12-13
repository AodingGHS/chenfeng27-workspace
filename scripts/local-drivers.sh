#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/local-drivers.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

L="$HOME/chenfeng-local/drivers"
rm -rf "$HOME/chenfeng-local"
mkdir -p "$L"

# symlink every driver except ArmCpu, which we patch
for d in "$HOME"/UniXNU/drivers/*/; do
  name=$(basename "$d")
  if [ "$name" = "ArmCpu" ]; then
    cp -r "$d" "$L/ArmCpu"
  else
    ln -s "$d" "$L/$name"
  fi
done

echo "== local drivers =="
ls -l "$L" | head -20

echo "== make sure the patch is in the copy =="
python3 - "$L/ArmCpu/ArmCpu.cpp" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old = 'extern "C" void (*arm64_platform_sleep_hook) (boolean_t boot_cpu) __attribute__((weak_import));'
new = ('// The weak import of a data symbol needs Apple\'s linker to stay undefined; the\n'
       '// cctools-port ld64 on Linux rejects it, so the cell is defined here and ArmCpu\n'
       '// installs its own hook below when the platform leaves it empty.\n'
       'extern "C" void (*arm64_platform_sleep_hook) (boolean_t boot_cpu) = 0;')
if "weak_import" in s:
    s = s.replace(old, new, 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("patched local copy")
else:
    print("already patched")
PYEOF
grep -n "arm64_platform_sleep_hook) (boolean_t" "$L/ArmCpu/ArmCpu.cpp" | head -3

echo "== rebuild with --local-drivers $(date) =="
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
time ./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$L" -j 16 2>&1 | tail -40
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/" 2>/dev/null
echo "LOCAL_DRIVERS_DONE $(date)"
