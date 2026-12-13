#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/nopatch-seal-test.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
ESP="$HOME/qemu-esp"
rm -f /tmp/np-k.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/np-k.macho
KARGS=$(python3 - <<'PY'
import tomllib, pathlib
b = tomllib.loads(pathlib.Path.home().joinpath('UniXNU-chenfeng/board.toml').read_text())
print(' '.join(b['payload']['kernel_args']))
PY
)
python3 "$HOME/UniXNU/out/chenfeng/tree/scripts/seal-source-crypto-kernel.py" /tmp/np-k.macho --kernel-args "$KARGS" 2>&1 | tail -2
cp -f /tmp/np-k.macho "$ESP/EFI/UniXNU/Payloads/kernel.macho"
echo "sealed unpatched kernel in the ESP"

SER="$HOME/qemu-np-serial.log"
rm -f "$SER"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"
qemu-system-aarch64 \
  -M virt,gic-version=3 -cpu cortex-a710 -m 1024 -smp 2 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd \
  -drive if=pflash,format=raw,file="$HOME/qemu-vars.fd" \
  -drive if=none,id=esp,format=raw,readonly=on,file=fat:"$ESP" \
  -device virtio-blk-pci,drive=esp \
  -device ramfb -device qemu-xhci -device usb-kbd -nic none \
  -display none -serial "file:$SER" -monitor none -no-reboot \
  -gdb tcp::1234 &
QPID=$!
sleep 45
cat > /tmp/gdb-np.cmd <<'GDB'
set pagination off
set confirm off
target remote :1234
printf "PC:\n"
p/x $pc
x/4i $pc
p/x $ESR_EL1
p/x $ELR_EL1
detach
GDB
timeout 60 gdb-multiarch -q -batch -x /tmp/gdb-np.cmd 2>&1 | tail -12
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "== serial tail =="
tail -6 "$SER" 2>/dev/null | tr -d '\000'
echo "NOPATCH_SEAL_TEST_DONE $(date)"
