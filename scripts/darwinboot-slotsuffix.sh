#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-slotsuffix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" "$W/build-logs/DarwinBoot.c.before-slotsuffix"

python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# 1. hoist AbNames to function scope
old_decl = '''  UINTN                        Size;
  UINTN                        Lba;
'''
new_decl = '''  UINTN                        Size;
  UINTN                        Lba;
  UINTN                        AbNames;
'''
assert old_decl in t
t = t.replace(old_decl, new_decl, 1)

old_census = '''    UINTN AbNames = 0;
    UINTN GptNames = 0;
'''
new_census = '''    UINTN GptNames = 0;
    AbNames = 0;
'''
assert old_census in t
t = t.replace(old_census, new_census, 1)

# 2. restore slot_suffix when the device is A/B and the field was wiped
old_read = '''    if (!EFI_ERROR (BlockIo->ReadBlocks (BlockIo, BlockIo->Media->MediaId, 0, Size, Sector)) &&
        (Size >= 2080)) {
      Print (L"DARWINBOOT: misc slot_suffix = %a\\n", (CHAR8 *)(Sector + 2048));
    }
'''
new_read = '''    if (!EFI_ERROR (BlockIo->ReadBlocks (BlockIo, BlockIo->Media->MediaId, 0, Size, Sector)) &&
        (Size >= 2080)) {
      Print (L"DARWINBOOT: misc slot_suffix = %a\\n", (CHAR8 *)(Sector + 2048));
      //
      // An A/B bootloader needs the slot suffix here; earlier whole-sector
      // writes wiped it.  Restore the first slot when it is empty.
      //
      if ((AbNames != 0) && (Sector[2048] == 0)) {
        CopyMem (Sector + 2048, L"_a", 6);
        Status = BlockIo->WriteBlocks (BlockIo, BlockIo->Media->MediaId, 0, Size, Sector);
        if (!EFI_ERROR (Status)) {
          Status = BlockIo->FlushBlocks (BlockIo);
        }
        ZeroMem (Sector, Size);
        if (!EFI_ERROR (BlockIo->ReadBlocks (BlockIo, BlockIo->Media->MediaId, 0, Size, Sector))) {
          Print (L"DARWINBOOT: slot_suffix restored: %a [%r]\\n", (CHAR8 *)(Sector + 2048), Status);
        }
      }
    }
'''
assert old_read in t
t = t.replace(old_read, new_read, 1)
p.write_text(t)
print('slot_suffix restore added (only when A/B and empty)')
PY

echo "=== the slot block ==="
sed -n '/misc slot_suffix = %a/,+22p' "$F"
echo "DARWINBOOT_SLOTSUFFIX_DONE"
