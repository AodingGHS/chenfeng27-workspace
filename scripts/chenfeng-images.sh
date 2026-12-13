#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/chenfeng-images.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"

cd "$HOME/UniXNU" || exit 1
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" -j 16 > /tmp/cf-payload.log 2>&1
echo "payload rc=$?"
tail -6 /tmp/cf-payload.log
ls -l "$PL" 2>/dev/null

echo "=== seal the kernel inside the payload volume (the panic-screen patch lands after the build seal) ==="
if [ -f "$PL" ]; then
  rm -f /tmp/cf-kernel.macho
  MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/cf-kernel.macho
  ls -l /tmp/cf-kernel.macho
  KARGS=$(python3 - <<'PY'
import tomllib, pathlib
b = tomllib.loads(pathlib.Path.home().joinpath('UniXNU-chenfeng/board.toml').read_text())
print(' '.join(b['payload']['kernel_args']))
PY
)
  python3 "$HOME/UniXNU/out/chenfeng/tree/scripts/seal-source-crypto-kernel.py" /tmp/cf-kernel.macho --kernel-args "$KARGS" 2>&1 | tail -3
  MTOOLS_SKIP_CHECK=1 mcopy -o -i "$PL" /tmp/cf-kernel.macho ::/EFI/UniXNU/Payloads/kernel.macho
  echo "payload resealed"
fi

echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$PL" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-xnu.img" 2>&1 | tail -8
ls -l "$W/out/vendor_boot-chenfeng-xnu.img" 2>/dev/null
echo "CHENFENG_IMAGES_DONE $(date)"
