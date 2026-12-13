#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-misc-edit.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" "$W/build-logs/DarwinBoot.c.before-misc"

python3 - "$F" <<'PY'
import pathlib, sys

path = pathlib.Path(sys.argv[1])
text = path.read_text()
if 'DarwinArmFastboot' in text:
    print('already patched')
    raise SystemExit(0)

# 1. include
anchor = '#include <Protocol/BlockIo.h>\n'
assert anchor in text
text = text.replace(anchor, anchor + '#include <Protocol/PartitionInfo.h>\n', 1)

# 2. forward declaration next to DarwinBreadcrumb's
anchor = 'STATIC VOID DarwinBreadcrumb (UINT64 FrameBuffer, UINT64 Stride, UINT64 Depth);\n'
assert anchor in text
text = text.replace(anchor, anchor + 'STATIC VOID DarwinArmFastboot (VOID);\n', 1)

# 3. the implementation, next to the breadcrumb painter
anchor = 'STATIC VOID\nDarwinBreadcrumb (\n'
assert anchor in text
impl = '''//
// Arm the Android bootloader command block in the "misc" partition with
// "bootonce-bootloader".  Every reset after this point (the entry probe's SMC
// reset, a fault, a watchdog) then comes back up in fastboot instead of the
// ABL menu, so the next image can be flashed without touching the buttons.
// The command is one-shot: the bootloader clears it when it consumes it, and
// this loader re-arms it on every boot.
//
STATIC
VOID
DarwinArmFastboot (
  VOID
  )
{
  EFI_STATUS                   Status;
  EFI_HANDLE                   *Handles;
  UINTN                        Count;
  UINTN                        Index;
  EFI_PARTITION_INFO_PROTOCOL  *Info;
  EFI_BLOCK_IO_PROTOCOL        *BlockIo;
  UINT8                        *Sector;
  UINTN                        Size;
  STATIC CONST CHAR8           Command[] = "bootonce-bootloader";

  Handles = NULL;
  Count   = 0;
  Status  = gBS->LocateHandleBuffer (ByProtocol, &gEfiPartitionInfoProtocolGuid, NULL, &Count, &Handles);
  if (EFI_ERROR (Status)) {
    Print (L"DARWINBOOT: no partition info protocol (%r); fastboot not armed\\n", Status);
    return;
  }
  for (Index = 0; Index < Count; Index++) {
    Info = NULL;
    if (EFI_ERROR (gBS->HandleProtocol (Handles[Index], &gEfiPartitionInfoProtocolGuid, (VOID **)&Info)) ||
        (Info == NULL) || (Info->Type != PARTITION_TYPE_GPT)) {
      continue;
    }
    if (StrCmp (Info->Info.Gpt.PartitionName, L"misc") != 0) {
      continue;
    }
    BlockIo = NULL;
    if (EFI_ERROR (gBS->HandleProtocol (Handles[Index], &gEfiBlockIoProtocolGuid, (VOID **)&BlockIo)) ||
        (BlockIo == NULL) || (BlockIo->Media == NULL) || !BlockIo->Media->MediaPresent ||
        BlockIo->Media->ReadOnly || (BlockIo->Media->BlockSize == 0)) {
      Print (L"DARWINBOOT: misc is not writable; fastboot not armed\\n");
      break;
    }
    Size   = BlockIo->Media->BlockSize;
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
    break;
  }
  FreePool (Handles);
}

'''
text = text.replace(anchor, impl + anchor, 1)

# 4. call it right after each breadcrumb, before the jump
anchor = '      DarwinBreadcrumb (Video[0], Video[2], Video[5]);\n'
assert text.count(anchor) == 2, text.count(anchor)
text = text.replace(anchor, anchor + '      DarwinArmFastboot ();\n')
anchor = '    DarwinBreadcrumb (Video[0], Video[2], Video[5]);\n'
if anchor in text:
    text = text.replace(anchor, anchor + '    DarwinArmFastboot ();\n')

path.write_text(text)
print('DarwinBoot.c patched: misc/bootonce-bootloader arming')
PY

echo
echo "=== the call sites ==="
grep -n "DarwinArmFastboot" "$F"
echo
echo "=== sha256 ==="
sha256sum "$F"
echo "DARWINBOOT_MISC_EDIT_DONE"
