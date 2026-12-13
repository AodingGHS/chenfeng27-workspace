#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-readback.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" "$W/build-logs/DarwinBoot.c.before-readback"

python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

old = '''    Size   = BlockIo->Media->BlockSize;
    Sector = AllocatePool (Size);
    if (Sector == NULL) {
      break;
    }
    ZeroMem (Sector, Size);
    CopyMem (Sector, Command, sizeof (Command));
    Status = BlockIo->WriteBlocks (BlockIo, BlockIo->Media->MediaId, 0, Size, Sector);
    if (!EFI_ERROR (Status)) {
      Status = BlockIo->FlushBlocks (BlockIo);
    }
    FreePool (Sector);
    Print (L"DARWINBOOT: misc %s bootonce-bootloader; resets land in fastboot\\n",
           EFI_ERROR (Status) ? L"refused" : L"armed");
'''
new = '''    Size   = BlockIo->Media->BlockSize;
    Sector = AllocatePool (Size);
    if (Sector == NULL) {
      break;
    }
    //
    // The command goes at the start of the partition; the A/B layout keeps a
    // second copy at 4 KiB (slot A) and 6 KiB (slot B), which is LBA 4096/size
    // and 6144/size for 512-byte sectors, so cover all three.
    //
    for (Lba = 0; Lba < 3; Lba++) {
      UINT64 Offset = (Lba == 0) ? 0 : ((Lba == 1) ? 4096 : 6144);
      UINT64 Block  = Offset / Size;
      if ((Offset % Size) != 0 || Block > BlockIo->Media->LastBlock) {
        continue;
      }
      ZeroMem (Sector, Size);
      CopyMem (Sector, Command, sizeof (Command));
      Status = BlockIo->WriteBlocks (BlockIo, BlockIo->Media->MediaId, Block, Size, Sector);
      if (!EFI_ERROR (Status)) {
        Status = BlockIo->FlushBlocks (BlockIo);
      }
      ZeroMem (Sector, Size);
      if (!EFI_ERROR (BlockIo->ReadBlocks (BlockIo, BlockIo->Media->MediaId, Block, Size, Sector))) {
        Print (L"DARWINBOOT: misc @%lu (lba %lu) = %a [%r]\\n",
               Offset, (UINT64)Block, (CHAR8 *)Sector, Status);
      } else {
        Print (L"DARWINBOOT: misc @%lu (lba %lu) unreadable [%r]\\n", Offset, (UINT64)Block, Status);
      }
      if (Lba == 0) {
        Print (L"DARWINBOOT: misc %s bootonce-bootloader; resets land in fastboot\\n",
               EFI_ERROR (Status) ? L"refused" : L"armed");
      }
    }
    FreePool (Sector);
'''
assert old in t, 'write block not found'
t = t.replace(old, new, 1)

# declare Lba
old_decl = '  UINTN                        Size;\n'
new_decl = '  UINTN                        Size;\n  UINTN                        Lba;\n'
assert old_decl in t
t = t.replace(old_decl, new_decl, 1)

p.write_text(t)
print('read-back verification + A/B offsets added')
PY

echo "=== the write/verify block ==="
sed -n '/The command goes at the start/,/FreePool (Sector);/p' "$F"
echo "DARWINBOOT_READBACK_DONE"
