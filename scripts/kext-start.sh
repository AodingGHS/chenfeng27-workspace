#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/kext-start.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
R="$HOME/UniXNU/out/chenfeng/kernel/kernel.json"

KEXT=$(python3 - "$R" <<'PYEOF'
import json, sys
d = json.load(open(sys.argv[1]))
m = d["module_entrypoints"].get("com.apple.kec.corecrypto", {})
print(hex(m.get("start_va", 0)))
PYEOF
)
REG=$(llvm-nm "$K" 2>/dev/null | awk '$3=="_register_crypto_functions"{print "0x"$1; exit}')
echo "corecrypto kmod_start: $KEXT"
echo "register_crypto_functions: $REG"

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-kext-serial.log"
rm -f "$SER"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"

qemu-system-aarch64 \
  -M virt -cpu cortex-a72 -m 1024 -smp 2 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd \
  -drive if=pflash,format=raw,file="$HOME/qemu-vars.fd" \
  -drive if=none,id=esp,format=raw,readonly=on,file=fat:"$ESP" \
  -device virtio-blk-pci,drive=esp \
  -device ramfb -device qemu-xhci -device usb-kbd -nic none \
  -display none -serial "file:$SER" -monitor none -no-reboot \
  -S -gdb tcp::1234 &
QPID=$!
sleep 2

cat > /tmp/gdb-kext.cmd <<GDB
set pagination off
set confirm off
target remote :1234
hbreak *$KEXT
hbreak *$REG
continue
printf "=== stop 1 ===\n"
info registers pc
continue
printf "=== stop 2 ===\n"
info registers pc
continue
printf "=== stop 3 ===\n"
info registers pc
GDB
timeout 150 gdb-multiarch -q -batch -x /tmp/gdb-kext.cmd 2>&1 | tail -30
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "KEXT_START_DONE $(date)"
