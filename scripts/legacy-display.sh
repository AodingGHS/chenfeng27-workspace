#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/legacy-display.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

echo "===== 1. the display driver lives in drivers/GopFramebuffer now; the build script wants NativeMobileDisplay ====="
L="$HOME/chenfeng-local/drivers"
if [ ! -e "$L/NativeMobileDisplay" ]; then
  ln -s "$HOME/UniXNU/drivers/GopFramebuffer" "$L/NativeMobileDisplay"
  echo "symlinked NativeMobileDisplay -> GopFramebuffer"
fi
ls -l "$L" | grep -E "NativeMobileDisplay|GopFramebuffer|ArmCpu"

echo "===== 2. add the legacy display archive ====="
python3 - "$DEV/board.toml" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "NativeLegacyDisplay" not in s:
    s = s.replace('  "build-arm-driver.py ArmCpu",',
                  '  "build-arm-driver.py ArmCpu",\n'
                  '  # framebuffer console: the kernel draws its own output on the GOP\n'
                  '  # framebuffer DarwinBoot hands over, which is the only way to see it\n'
                  '  # without UART.\n'
                  '  "build-arm-driver.py NativeLegacyDisplay",')
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("archive added")
else:
    print("archive already present")
PYEOF
sed -n '/^\[kernel\]/,/^\[kernel.prelink\]/p' "$DEV/board.toml"

echo "===== 3. switch the defconfig switch on ====="
F="$DEV/configs/chenfeng_defconfig"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
s = s.replace("# CONFIG_XNU_NATIVE_LEGACY_DISPLAY is not set", "CONFIG_XNU_NATIVE_LEGACY_DISPLAY=y")
if "CONFIG_XNU_NATIVE_LEGACY_DISPLAY=y" not in s:
    s = s.rstrip("\n") + "\nCONFIG_XNU_NATIVE_LEGACY_DISPLAY=y\n"
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("legacy display on")
PYEOF
grep -n "DISPLAY" "$F"

echo "===== 4. regenerate .config ====="
cd "$HOME/UniXNU" || exit 1
./unixnu defconfig chenfeng_defconfig -D "$DEV" 2>&1 | tail -3
grep -i "legacy_display\|build_archives" "$HOME/UniXNU/out/chenfeng/.config" 2>/dev/null

echo "===== 5. kernel $(date) ====="
./unixnu build kernel -D "$DEV" --local-drivers "$L" -j 16 2>&1 | tail -30
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "===== 6. payload ====="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" -j 16 2>&1 | tail -12
echo "PAYLOAD_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/payload/payload.img" 2>/dev/null
echo "LEGACY_DISPLAY_DONE $(date)"
