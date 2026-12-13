#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-kernel.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

echo "===== 1. enable the QEMU platform expert ====="
python3 - "$DEV" <<'PYEOF'
import pathlib, sys
dev = pathlib.Path(sys.argv[1])
f = dev / "configs/chenfeng_defconfig"
s = f.read_text(encoding="utf-8")
if "CONFIG_XNU_ARMVIRT_PLATFORM=y" not in s:
    s = s.rstrip("\n") + "\n# QEMU virt platform expert: lets the kernel boot and print in QEMU\n# without any phone-side hardware.\nCONFIG_XNU_ARMVIRT_PLATFORM=y\n"
    f.write_text(s, encoding="utf-8")
    print("defconfig: ArmVirtPlatform on")
else:
    print("defconfig: already on")

b = dev / "board.toml"
t = b.read_text(encoding="utf-8")
if "ArmVirtPlatform" not in t:
    t = t.replace('  "build-arm-driver.py ArmCpu",',
                  '  "build-arm-driver.py ArmCpu",\n  "build-arm-driver.py ArmVirtPlatform",')
    b.write_text(t, encoding="utf-8", newline="\n")
    print("board: ArmVirtPlatform archive added")
else:
    print("board: already present")
PYEOF
grep -n "ARMVIRT" "$DEV/configs/chenfeng_defconfig"
sed -n '/^\[kernel\]/,/^\[kernel.prelink\]/p' "$DEV/board.toml"

echo "===== 2. rebuild .config and the kernel ====="
cd "$HOME/UniXNU" || exit 1
./unixnu defconfig chenfeng_defconfig -D "$DEV" 2>&1 | tail -2
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -20
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "QEMU_KERNEL_DONE $(date)"
