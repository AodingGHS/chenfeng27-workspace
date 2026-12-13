#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/image4-bzero3.log"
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

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-image4c-serial.log"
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

{
  echo "set pagination off"
  echo "set confirm off"
  echo "target remote :1234"
  echo "hbreak *$IMG4"
  echo "continue"
  echo "printf \"image4 started\\n\""
  echo "hbreak *$BZ"
  for i in 1 2 3 4 5 6 7 8; do
    echo "continue"
    echo "printf \"bzero $i: \""
    echo "p/x \$lr"
    echo "p/x \$x0"
    echo "p/x \$x1"
  done
} > /tmp/gdb-img4c.cmd

timeout 200 gdb-multiarch -q -batch -x /tmp/gdb-img4c.cmd 2>&1 | tail -60
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "IMAGE4_BZERO3_DONE $(date)"
