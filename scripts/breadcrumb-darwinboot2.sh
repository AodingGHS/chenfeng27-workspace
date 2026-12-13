#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/breadcrumb-darwinboot2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "STATIC VOID DarwinBreadcrumb (UINT64" in s:
    print("prototype already present")
    raise SystemExit(0)
anchor = "VOID EFIAPI DarwinFlush (UINT64 Memory, UINT64 Size);"
proto = anchor + "\nSTATIC VOID DarwinBreadcrumb (UINT64 FrameBuffer, UINT64 Stride, UINT64 Depth);"
if anchor not in s:
    raise SystemExit("declaration anchor missing")
open(p, "w", encoding="utf-8", newline="\n").write(s.replace(anchor, proto, 1))
print("prototype added")
PYEOF
grep -n "DarwinBreadcrumb" "$F" | head -5

echo "=== rebuild the UEFI firmware $(date) ==="
cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate 2>/dev/null
python3 build_uefi.py -d chenfeng 2>&1 | tail -4
ls -l Mu-chenfeng.img 2>/dev/null

echo "=== repack the iPad vendor_boot $(date) ==="
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
export CHENFENG_PMGR_FULL=1
cd "$HOME/UniXNU" || exit 1
./unixnu vendor_boot -D "$HOME/UniXNU-chenfeng" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-crumb.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-crumb.img"
echo "BREADCRUMB_DARWINBOOT2_DONE $(date)"
