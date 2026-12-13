#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-misc-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" "$W/build-logs/DarwinBoot.c.before-miscpatch"

python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

start = t.index('    //\n    // The command goes at the start of the partition;')
end = t.index('    FreePool (Sector);\n', start) + len('    FreePool (Sector);\n')
old = t[start:end]

new = '''    Size = BlockIo->Media->BlockSize;
    //
    // Preserve everything else in the sectors: only the 32-byte command field
    // of each bootloader_message is replaced.  Zeroing a whole 4 KiB sector
    // would also wipe slot_suffix at offset 2048, which the bootloader uses to
    // pick the slot.
    //
    Sector = AllocatePool (Size);
    if (Sector == NULL) {
      break;
    }
    if (!EFI_ERROR (BlockIo->ReadBlocks (BlockIo, BlockIo->Media->MediaId, 0, Size, Sector)) &&
        (Size >= 2080)) {
      Print (L"DARWINBOOT: misc slot_suffix = %a\\n", (CHAR8 *)(Sector + 2048));
    }
    //
    // Primary message at 0, then the A/B slot messages at 4096 and 6144.
    //
    for (Lba = 0; Lba < 3; Lba++) {
      UINT64 Offset = (Lba == 0) ? 0 : ((Lba == 1) ? 4096 : 6144);
      UINT64 Block  = Offset / Size;
      UINTN  InBlock = (UINTN)(Offset % Size);
      if (Block > BlockIo->Media->LastBlock || (InBlock + 32) > Size) {
        continue;
      }
      if (EFI_ERROR (BlockIo->ReadBlocks (BlockIo, BlockIo->Media->MediaId, Block, Size, Sector))) {
        Print (L"DARWINBOOT: misc @%lu unreadable\\n", Offset);
        continue;
      }
      ZeroMem (Sector + InBlock, 32);
      CopyMem (Sector + InBlock, Command, sizeof (Command));
      Status = BlockIo->WriteBlocks (BlockIo, BlockIo->Media->MediaId, Block, Size, Sector);
      if (!EFI_ERROR (Status)) {
        Status = BlockIo->FlushBlocks (BlockIo);
      }
      ZeroMem (Sector, Size);
      if (!EFI_ERROR (BlockIo->ReadBlocks (BlockIo, BlockIo->Media->MediaId, Block, Size, Sector))) {
        Print (L"DARWINBOOT: misc @%lu (lba %lu+%lu) = %a [%r]\\n",
               Offset, (UINT64)Block, (UINT64)InBlock, (CHAR8 *)(Sector + InBlock), Status);
      }
      if (Lba == 0) {
        Print (L"DARWINBOOT: misc %s bootonce-bootloader; resets land in fastboot\\n",
               EFI_ERROR (Status) ? L"refused" : L"armed");
      }
    }
    FreePool (Sector);
'''
t = t[:start] + new + t[end:]
p.write_text(t)
print('misc patching now preserves the rest of each sector')
PY

echo "=== the new block ==="
sed -n '/Preserve everything else in the sectors/,/FreePool (Sector);/p' "$F"
echo "DARWINBOOT_MISC_PATCH_DONE"
