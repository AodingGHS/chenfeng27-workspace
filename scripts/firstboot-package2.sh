#!/usr/bin/env bash
# Rebuild the first-screen vendor_boot with the CORRECT UniXNU layout:
#   /EFI/UniXNU/unixnu.toml          (type = "xnu", path = kernel.macho)
#   /EFI/UniXNU/kernel.macho
#   /EFI/UniXNU/kernel.macho.adt
#   /EFI/UniXNU/kernel.macho.trustcache
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/firstboot-package2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"

KERNEL="$W/out/firstboot/kernel.macho"
ADT="$W/build-logs/firstboot/kernel.macho.adt"
TRUST="$W/ios27/inputs/24A446/d93ap/StaticTrustCache"
STOCK="$W/out/vendor_boot-chenfeng-handoff-check.img"
FAT="$W/out/firstboot/ramdisk2.img"
OUTIMG="$W/out/vendor_boot-chenfeng27-firstboot.img"

# 1) correct config
mkdir -p "$W/out/firstboot/espsrc/EFI/UniXNU"
cat > "$W/out/firstboot/espsrc/EFI/UniXNU/unixnu.toml" <<'EOF'
# First-screen boot entry for the chenfeng27 arm64e kernel.
# The config, the kernel and its .adt/.trustcache companions must all live in /EFI/UniXNU:
# DarwinBoot resolves the companions as <kernel path>.adt and <kernel path>.trustcache.
version = 1

[boot]
timeout = 30
default = "first-screen"

[ui]
title = "CHENFENG"

[[entry]]
id = "first-screen"
title = "Boot kernel.macho (cpu0, video console)"
type = "xnu"
path = "kernel.macho"
args = "-v debug=0x14e cpus=1"
EOF
cp "$KERNEL" "$W/out/firstboot/espsrc/EFI/UniXNU/kernel.macho"
cp "$ADT"    "$W/out/firstboot/espsrc/EFI/UniXNU/kernel.macho.adt"
cp "$TRUST"  "$W/out/firstboot/espsrc/EFI/UniXNU/kernel.macho.trustcache"

# 2) FAT with the ESP layout
rm -f "$FAT"
TOTAL=$(( $(stat -c%s "$KERNEL") + $(stat -c%s "$ADT") + $(stat -c%s "$TRUST") + 600 ))
SIZE=$(( (TOTAL + 500000 + 511) / 512 * 512 ))
echo "files total: $TOTAL -> FAT size: $SIZE"
truncate -s "$SIZE" "$FAT"
mkfs.fat -F 32 -s 8 -n UNIXNU "$FAT" >/dev/null 2>&1
mmd -i "$FAT" ::/EFI ::/EFI/UniXNU
mcopy -i "$FAT" "$W/out/firstboot/espsrc/EFI/UniXNU/unixnu.toml"              ::/EFI/UniXNU/unixnu.toml
mcopy -i "$FAT" "$W/out/firstboot/espsrc/EFI/UniXNU/kernel.macho"              ::/EFI/UniXNU/kernel.macho
mcopy -i "$FAT" "$W/out/firstboot/espsrc/EFI/UniXNU/kernel.macho.adt"          ::/EFI/UniXNU/kernel.macho.adt
mcopy -i "$FAT" "$W/out/firstboot/espsrc/EFI/UniXNU/kernel.macho.trustcache"   ::/EFI/UniXNU/kernel.macho.trustcache
echo "--- FAT listing"
mdir -i "$FAT" ::/EFI/UniXNU

# 3) pack + verify
python3 - "$STOCK" "$FAT" "$OUTIMG" <<'PY'
import sys
from pathlib import Path
sys.path.insert(0, '/home/sx/UniXNU-fork/scripts')
from unixnu import vendor_boot
stock, fat, out = (Path(x) for x in sys.argv[1:4])
parts = vendor_boot.parse(stock.read_bytes())
image, report = vendor_boot.pack(parts, fat.read_bytes())
out.write_bytes(image)
print('wrote', out, len(image), 'bytes')
PY
echo "--- sha256"
sha256sum "$OUTIMG"
echo "FIRSTBOOT_PACKAGE2_DONE"
