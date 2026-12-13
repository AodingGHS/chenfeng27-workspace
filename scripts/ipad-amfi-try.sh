#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ipad-amfi.try.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
TOML="$ESP/EFI/UniXNU/unixnu.toml"
python3 - "$TOML" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "amfi_get_out_of_my_way" not in s:
    s = s.replace('debug=0x14e', 'debug=0x14e amfi_get_out_of_my_way=1 cs_enforcement_disable=1', 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("amfi bypass arguments added")
else:
    print("already present")
PYEOF
grep -n "^args" "$TOML"

SER="$HOME/qemu-ipad-amfi-serial.log"
rm -f "$SER"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"
qemu-system-aarch64 \
  -M virt,gic-version=3 -cpu cortex-a710 -m 2048 -smp 2 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd \
  -drive if=pflash,format=raw,file="$HOME/qemu-vars.fd" \
  -drive if=none,id=esp,format=raw,readonly=on,file=fat:"$ESP" \
  -device virtio-blk-pci,drive=esp \
  -device ramfb -device qemu-xhci -device usb-kbd -nic none \
  -display none -serial "file:$SER" -monitor none -no-reboot &
QPID=$!
sleep 45
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "== serial tail =="
tail -6 "$SER" 2>/dev/null | tr -d '\000'
echo "IPAD_AMFI_TRY_DONE $(date)"
