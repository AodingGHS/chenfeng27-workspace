#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-run.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

echo "===== 1. drop the display archive again (it cannot link yet), keep ArmVirtPlatform ====="
python3 - "$DEV" <<'PYEOF'
import pathlib, sys
dev = pathlib.Path(sys.argv[1])
f = dev / "configs/chenfeng_defconfig"
s = f.read_text(encoding="utf-8")
s = s.replace("CONFIG_XNU_NATIVE_MOBILE_DISPLAY=y", "# CONFIG_XNU_NATIVE_MOBILE_DISPLAY is not set")
f.write_text(s, encoding="utf-8")
b = dev / "board.toml"
t = b.read_text(encoding="utf-8")
t = t.replace('  "make-display-archive.py",\n', '')
b.write_text(t, encoding="utf-8", newline="\n")
print("display off, archive entry removed")
PYEOF
grep -n "DISPLAY\|ARMVIRT" "$DEV/configs/chenfeng_defconfig"
grep -n "make-display-archive\|ArmVirtPlatform" "$DEV/board.toml" || true

cd "$HOME/UniXNU" || exit 1
./unixnu defconfig chenfeng_defconfig -D "$DEV" 2>&1 | tail -2
echo "===== 2. kernel with ArmVirtPlatform $(date) ====="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -12
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "QEMU_RUN_DONE $(date)"
