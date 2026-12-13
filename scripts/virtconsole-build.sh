#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/virtconsole-build.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

echo "===== 1. enable the virtio console component ====="
python3 - "$DEV" <<'PYEOF'
import pathlib, sys
dev = pathlib.Path(sys.argv[1])
f = dev / "configs/chenfeng_defconfig"
s = f.read_text(encoding="utf-8")
if "CONFIG_XNU_NATIVE_VIRTIO_CONSOLE=y" not in s:
    s = s.rstrip("\n") + "\n# QEMU console: virtio-mmio console, so kernel output reaches a socket\nCONFIG_XNU_NATIVE_VIRTIO_CONSOLE=y\n"
    f.write_text(s, encoding="utf-8")
    print("defconfig: virtio console on")
b = dev / "board.toml"
t = b.read_text(encoding="utf-8")
if "NativeVirtioConsole" not in t:
    t = t.replace('  "build-arm-driver.py ArmVirtPlatform",',
                  '  "build-arm-driver.py ArmVirtPlatform",\n  "build-arm-driver.py NativeVirtioConsole",')
    b.write_text(t, encoding="utf-8", newline="\n")
    print("board: archive added")
PYEOF
grep -n "VIRTIO_CONSOLE" "$DEV/configs/chenfeng_defconfig"; grep -n "NativeVirtioConsole" "$DEV/board.toml"

cd "$HOME/UniXNU" || exit 1
./unixnu defconfig chenfeng_defconfig -D "$DEV" 2>&1 | tail -2
echo "===== 2. kernel $(date) ====="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -14
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "VIRTCONSOLE_BUILD_DONE $(date)"
