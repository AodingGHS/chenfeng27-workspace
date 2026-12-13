#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-adt.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

A="$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho.adt"
dtc -I dtb -O dts -f "$A" > /tmp/qemu-adt.dts 2>/dev/null
echo "== memory / chosen of the QEMU ADT =="
grep -n -A6 "memory" /tmp/qemu-adt.dts | head -20
echo "---"
grep -n -A20 "chosen" /tmp/qemu-adt.dts | head -30
echo
echo "== linear-map sanity: FAR 0xfffffff806c5e000 vs declared DRAM =="
python3 - <<'EOF'
far = 0xfffffff806c5e000
for base in (0xfffffff800000000, 0xfffffff000000000, 0xfffffff007000000):
    print(f"  if linear map base {base:#x}: phys = {far - base:#x}")
EOF
echo "QEMU_ADT_DONE"
