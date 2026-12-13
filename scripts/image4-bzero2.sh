#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/image4-bzero2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
BZ=$(llvm-nm "$K" 2>/dev/null | awk '$3=="_bzero"{print "0x"$1; exit}')
IMG4=$(python3 - "$HOME/UniXNU/out/chenfeng/kernel/kernel.json" <<'PYEOF'
import json, sys
d = json.load(open(sys.argv[1]))
print(hex(d["module_entrypoints"]["com.apple.security.AppleImage4"]["start_va"]))
PYEOF
)
echo "bzero=$BZ image4_start=$IMG4"

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-image4b-serial.log"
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

cat > /tmp/gdb-img4b.cmd <<GDB
set pagination off
set confirm off
set target-async off
set non-stop off
target remote :1234
hbreak *$IMG4
continue
printf "=== AppleImage4 kmod_start reached ===\n"
hbreak *$BZ
continue
printf "bzero A: "; info registers lr x0 x1
continue
printf "bzero B: "; info registers lr x0 x1
continue
printf "bzero C: "; info registers lr x0 x1
continue
printf "bzero D: "; info registers lr x0 x1
continue
printf "bzero E: "; info registers lr x0 x1
GDB
timeout 180 gdb-multiarch -q -batch -x /tmp/gdb-img4b.cmd 2>&1 | tail -45
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "IMAGE4_BZERO2_DONE $(date)"
