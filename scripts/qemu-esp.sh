#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-esp.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
EXPORT=/mnt/e/新建文件夹/../nosuch 2>/dev/null || true
ESP="$HOME/qemu-esp"
SER="$HOME/qemu-serial.log"

echo "===== stage the ESP ===== $(date)"
rm -rf "$ESP"; mkdir -p "$ESP/EFI/BOOT" "$ESP/EFI/UniXNU/Payloads" "$ESP/EFI/UniXNU/Drivers"

UNIXNU_EFI=$(find "$HOME/mu-silicium/Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/UniXNUPkg" -name "UniXNU.efi" | head -1)
DARWIN_EFI=$(find "$HOME/mu-silicium/Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/DarwinBootPkg" -name "DarwinBoot.efi" | head -1)
echo "UniXNU.efi   : $UNIXNU_EFI"
echo "DarwinBoot.efi: $DARWIN_EFI"
cp "$UNIXNU_EFI" "$ESP/EFI/BOOT/BOOTAA64.EFI"
cp "$DARWIN_EFI" "$ESP/EFI/UniXNU/Drivers/DarwinBoot.efi"
cp "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$ESP/EFI/UniXNU/Payloads/kernel.macho"

echo "== QEMU ADT =="
cd "$HOME/UniXNU" || exit 1
python3 scripts/qemu-entry/make-dt.py --armvirt --armcpu --smp 2 \
  --owned-memory-size 0x20000000 \
  --output "$ESP/EFI/UniXNU/Payloads/kernel.macho.adt" 2>&1 | tail -5
ls -l "$ESP/EFI/UniXNU/Payloads/"

echo "== unixnu.toml =="
cat > "$ESP/EFI/UniXNU/unixnu.toml" <<'TOML'
version = 1

[boot]
timeout = 2
default = "xnu"

[ui]
title = "chenfeng QEMU"
logo = false
console = "graphics"

[[driver]]
path = "Drivers/DarwinBoot.efi"
connect = true

[[entry]]
id = "xnu"
title = "chenfeng QEMU: XNU entry"
type = "xnu"
path = "Payloads/kernel.macho"
args = "-v serial=3 debug=0x14e kt_fixed_zones=120 boot-progress=2"

[[entry]]
id = "reset"
title = "Restart"
type = "action"
action = "reset"
TOML
ls -l "$ESP/EFI/UniXNU/"

echo "== run QEMU (serial captured) =="
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd" 2>/dev/null
rm -f "$SER"
timeout 90 qemu-system-aarch64 \
  -machine virt,gic-version=3 \
  -cpu max -smp 2 -m 2G \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd \
  -drive if=pflash,format=raw,file="$HOME/qemu-vars.fd" \
  -drive file=fat:ro:"$ESP",format=raw,if=virtio \
  -display none -serial "file:$SER" -monitor none 2>&1 | tail -5
echo "qemu rc=$?"
echo "== serial log (last 80 lines) =="
tail -80 "$SER" 2>/dev/null
echo "== markers =="
grep -c "UNIXNU" "$SER" 2>/dev/null
grep -m5 -i "DARWINBOOT\|panic\|Unable to find" "$SER" 2>/dev/null
echo "QEMU_ESP_DONE $(date)"
