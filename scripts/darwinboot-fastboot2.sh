#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-fastboot2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="/home/sx/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

helper = r'''
// ---- reboot to fastboot ------------------------------------------------------------------
// Write the AOSP bootloader control block ("boot-fastboot") into the misc partition and reset, so
// the next ABL pass lands in fastboot instead of Android. Triggered by the payload file
// \EFI\UniXNU\Payloads\fastboot (any content).

#pragma pack(1)
typedef struct {
  EFI_GUID Type;
  EFI_GUID Unique;
  UINT64   First;
  UINT64   Last;
  UINT64   Attributes;
  CHAR16   Name[36];
} DARWIN_MISC_ENTRY;

typedef struct {
  UINT64   Signature;
  UINT32   Revision;
  UINT32   HeaderSize;
  UINT32   HeaderCrc;
  UINT32   Reserved;
  UINT64   MyLba;
  UINT64   AlternateLba;
  UINT64   FirstUsable;
  UINT64   LastUsable;
  EFI_GUID DiskGuid;
  UINT64   PartitionEntryLba;
  UINT32   NumberOfEntries;
  UINT32   EntrySize;
  UINT32   EntriesCrc;
} DARWIN_MISC_HEADER;
#pragma pack()

static BOOLEAN
MiscEntryName (
  CONST DARWIN_MISC_ENTRY  *Entry
  )
{
  CONST CHAR16 *Want = L"misc";
  UINTN         index;

  for (index = 0; Want[index] != 0; index++) {
    if (Entry->Name[index] != Want[index]) {
      return FALSE;
    }
  }
  return TRUE;
}

static EFI_STATUS
RebootToFastboot (
  VOID
  )
{
  EFI_HANDLE             *handles;
  UINTN                   count;
  UINTN                   index;
  EFI_STATUS              status;
  EFI_BLOCK_IO_PROTOCOL  *disk;
  UINT8                   header[512];
  DARWIN_MISC_HEADER     *gpt;
  DARWIN_MISC_ENTRY      *entries;
  UINTN                   bytes;
  UINTN                   entry;

  handles = NULL;
  count   = 0;
  status  = gBS->LocateHandleBuffer (ByProtocol, &gEfiBlockIoProtocolGuid, NULL, &count, &handles);
  if (EFI_ERROR (status)) {
    return status;
  }
  for (index = 0; index < count; index++) {
    if (EFI_ERROR (gBS->HandleProtocol (handles[index], &gEfiBlockIoProtocolGuid, (VOID **)&disk)) ||
        (disk->Media == NULL) || disk->Media->LogicalPartition || (disk->Media->BlockSize != 512)) {
      continue;
    }
    if (EFI_ERROR (disk->ReadBlocks (disk, disk->Media->MediaId, 1, sizeof (header), header))) {
      continue;
    }
    gpt = (DARWIN_MISC_HEADER *)header;
    if (gpt->Signature != 0x5452415020494645ULL) {
      continue;
    }
    if ((gpt->NumberOfEntries == 0) || (gpt->NumberOfEntries > 128) || (gpt->EntrySize != 128)) {
      continue;
    }
    bytes   = gpt->NumberOfEntries * gpt->EntrySize;
    entries = AllocatePool (bytes);
    if (entries == NULL) {
      continue;
    }
    if (!EFI_ERROR (disk->ReadBlocks (disk, disk->Media->MediaId, gpt->PartitionEntryLba, bytes, entries))) {
      for (entry = 0; entry < gpt->NumberOfEntries; entry++) {
        UINT8 bcb[512];

        if (!MiscEntryName (&entries[entry])) {
          continue;
        }
        ZeroMem (bcb, sizeof (bcb));
        AsciiStrCpyS ((CHAR8 *)bcb, 32, "boot-fastboot");
        Print (L"DARWINBOOT: misc at LBA %lx, writing boot-fastboot\n", entries[entry].First);
        status = disk->WriteBlocks (disk, disk->Media->MediaId, entries[entry].First, sizeof (bcb), bcb);
        if (!EFI_ERROR (status)) {
          disk->FlushBlocks (disk);
          Print (L"DARWINBOOT: resetting to fastboot\n");
          gRT->ResetSystem (EfiResetCold, EFI_SUCCESS, 0, NULL);
          CpuDeadLoop ();
        }
      }
    }
    FreePool (entries);
  }
  FreePool (handles);
  return EFI_NOT_FOUND;
}

'''
anchor = 'STATIC\nEFI_STATUS\nEFIAPI\nBoot ('
assert anchor in t, 'Boot anchor'
t = t.replace(anchor, helper + anchor, 1)

old = '''  Status = Fs->OpenVolume (Fs, &Root);
  if (EFI_ERROR (Status)) { return Status; }
  Status = ReadFile (Root, Request->KernelPath, KERNEL_LIMIT, &Image, &ImageSize);'''
new = '''  Status = Fs->OpenVolume (Fs, &Root);
  if (EFI_ERROR (Status)) { return Status; }
  {
    UINT8 *Marker = NULL;
    UINTN  MarkerSize = 0;
    if (!EFI_ERROR (ReadFile (Root, L"\\\\EFI\\\\UniXNU\\\\Payloads\\\\fastboot", 64, &Marker, &MarkerSize))) {
      if (Marker != NULL) { FreePool (Marker); }
      Print (L"DARWINBOOT: fastboot marker present\\n");
      RebootToFastboot ();
    }
  }
  Status = ReadFile (Root, Request->KernelPath, KERNEL_LIMIT, &Image, &ImageSize);'''
assert old in t, 'OpenVolume anchor'
t = t.replace(old, new, 1)
p.write_text(t)
print('helper inserted before STATIC Boot; marker check added')
PY
grep -n 'RebootToFastboot\|fastboot marker' "$F" | head -6
echo "DARWINBOOT_FASTBOOT2_DONE"
