#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bootstrap-source.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV" <<'PYEOF'
import pathlib, sys
dev = pathlib.Path(sys.argv[1])
f = dev / "configs/chenfeng_defconfig"
s = f.read_text(encoding="utf-8")
s = s.replace('CONFIG_XNU_CRYPTO_BOOTSTRAP="prelinked"', 'CONFIG_XNU_CRYPTO_BOOTSTRAP="source"')
f.write_text(s, encoding="utf-8")
print("bootstrap -> source")
PYEOF
grep -n "CRYPTO_BOOTSTRAP" "$DEV/configs/chenfeng_defconfig"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
./unixnu defconfig chenfeng_defconfig -D "$DEV" 2>&1 | tail -2
echo "== rebuild $(date) =="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -12
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
NOCTF="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
ls -l "$NOCTF" 2>/dev/null
cp "$NOCTF" "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" 2>/dev/null && echo "ESP payload = raw fixture kernel"
echo "BOOTSTRAP_SOURCE_DONE $(date)"
