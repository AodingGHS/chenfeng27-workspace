#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bootargs-cs.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
TOML="$ESP/EFI/UniXNU/unixnu.toml"
python3 - "$TOML" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old_args = 'args = "-v serial=3 debug=0x14e kt_fixed_zones=120 boot-progress=2"'
new_args = ('args = "-v serial=3 debug=0x14e kt_fixed_zones=120 boot-progress=2 '
            'amfi_get_out_of_my_way=1 cs_enforcement_disable=1"')
if old_args in s:
    s = s.replace(old_args, new_args, 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("boot args updated")
else:
    print("args line not found; current:")
    for line in s.splitlines():
        if line.startswith("args"):
            print("  ", line)
PYEOF
grep -n "^args" "$TOML"

SER="$HOME/qemu-cs-serial.log"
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
  -gdb tcp::1234 &
QPID=$!
sleep 30
cat > /tmp/gdb-cs.cmd <<'GDB'
set pagination off
set confirm off
target remote :1234
printf "PC after amfi/cs boot args:\n"
p/x $pc
x/4i $pc
detach
GDB
timeout 60 gdb-multiarch -q -batch -x /tmp/gdb-cs.cmd 2>&1 | tail -12
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "== serial tail =="
tail -4 "$SER" 2>/dev/null | tr -d '\000'
echo "BOOTARGS_CS_DONE $(date)"
