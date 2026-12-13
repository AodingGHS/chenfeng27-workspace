#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/breadcrumb-darwinboot.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" /tmp/DarwinBoot.c.bak

python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "DarwinBreadcrumb" in s:
    print("already patched")
    raise SystemExit(0)

helper = '''STATIC VOID
DarwinBreadcrumb (
  UINT64 FrameBuffer,
  UINT64 Stride,
  UINT64 Depth
  )
{
  //
  // Paint a magenta block in the top-left corner and leave it there. It is the
  // last thing this loader draws before the kernel takes over, so seeing it on
  // the panel proves the hand-off happened even when the kernel dies silently.
  //
  if ((FrameBuffer != 0) && (Depth == 32) && (Stride >= 2048)) {
    volatile UINT32 *Screen = (volatile UINT32 *)(UINTN)FrameBuffer;
    UINTN            Row;
    UINTN            Column;
    for (Row = 0; Row < 64; Row++) {
      for (Column = 0; Column < 512; Column++) {
        Screen[(Row * (Stride / 4)) + Column] = 0x00FF00FF;
      }
    }
  }
}

'''
anchor = "STATIC UNIXNU_LOADER_PROTOCOL mLoader ="
if anchor not in s:
    raise SystemExit("mLoader anchor missing")
s = s.replace(anchor, helper + anchor, 1)

old = "        DarwinEnter (ArgsAddress, Address + Kernel.Entry - Kernel.Base, Address, WindowSize, Video[0], Video[2] * Video[4]);"
new = ("        DarwinBreadcrumb (Video[0], Video[2], Video[5]);\n" + old)
count = s.count(old)
s = s.replace(old, new)
old2 = "      DarwinEnter (ArgsAddress, Address + Kernel.Entry - Kernel.Base, Address, HeadSize, Video[0], Video[2] * Video[4]);"
new2 = ("      DarwinBreadcrumb (Video[0], Video[2], Video[5]);\n" + old2)
count2 = s.count(old2)
s = s.replace(old2, new2)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print(f"patched {count + count2} hand-off site(s)")
PYEOF
grep -n -A2 "DarwinBreadcrumb (Video" "$F" | head -8

echo "=== rebuild the UEFI firmware $(date) ==="
cd "$HOME/mu-silicium" || exit 1
cp -f Resources/ramdisk.empty Resources/ramdisk 2>/dev/null
. .venv/bin/activate 2>/dev/null
python3 build_uefi.py -d chenfeng 2>&1 | tail -6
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
echo "BREADCRUMB_DARWINBOOT_DONE $(date)"
