#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-fastboot.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="/home/sx/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" "$W/build-logs/DarwinBoot.c.before-fastboot"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

helper = r'''
// ---- reboot to fastboot ------------------------------------------------------------------
// Write the AOSP bootloader control block ("boot-fastboot") into the misc partition and reset,
// so the next ABL pass lands in fastboot instead of Android. Triggered by the payload file
// \EFI\UniXNU\Payloads\fastboot (any content).

#pragma pack(1)
typedef struct {
  EFI_GUID Type;
  EFI_GUID Unique;
  EFI_LBA  First;
  EFI_LBA  Last;
  UINT64   Attributes;
  CHAR16   Name[36];
} DARWIN_GPT_ENTRY;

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
} DARWIN_GPT_HEADER;
#pragma pack()

STATIC
BOOLEAN
GptNameIsMisc (
  IN CONST DARWIN_GPT_ENTRY  *Entry
  )
{
  CONST CHAR16 *Want = L"misc";
  UINTN         Index;

  for (Index = 0; Want[Index] != 0; Index++) {
    if (Entry->Name[Index] != Want[Index]) {
      return FALSE;
    }
  }
  return TRUE;
}

STATIC
EFI_STATUS
RebootToFastboot (
  VOID
  )
{
  EFI_HANDLE               *Handles;
  UINTN                     Count;
  UINTN                     Index;
  EFI_STATUS                Status;
  EFI_BLOCK_IO_PROTOCOL    *Disk;
  UINT8                     Header[512];
  DARWIN_GPT_HEADER        *Gpt;
  DARWIN_GPT_ENTRY         *Entries;
  UINTN                     Bytes;
  UINTN                     Entry;

  Handles = NULL;
  Count   = 0;
  Status  = gBS->LocateHandleBuffer (ByProtocol, &gEfiBlockIoProtocolGuid, NULL, &Count, &Handles);
  if (EFI_ERROR (Status)) {
    return Status;
  }
  for (Index = 0; Index < Count; Index++) {
    if (EFI_ERROR (gBS->HandleProtocol (Handles[Index], &gEfiBlockIoProtocolGuid, (VOID **)&Disk)) ||
        (Disk->Media == NULL) || Disk->Media->LogicalPartition || (Disk->Media->BlockSize != 512)) {
      continue;
    }
    if (EFI_ERROR (Disk->ReadBlocks (Disk, Disk->Media->MediaId, 1, sizeof (Header), Header))) {
      continue;
    }
    Gpt = (DARWIN_GPT_HEADER *)Header;
    if (Gpt->Signature != 0x5452415020494645ULL) {   // "EFI PART"
      continue;
    }
    if ((Gpt->NumberOfEntries == 0) || (Gpt->NumberOfEntries > 128) || (Gpt->EntrySize != 128)) {
      continue;
    }
    Bytes   = Gpt->NumberOfEntries * Gpt->EntrySize;
    Entries = AllocatePool (Bytes);
    if (Entries == NULL) {
      continue;
    }
    if (!EFI_ERROR (Disk->ReadBlocks (Disk, Disk->Media->MediaId, Gpt->PartitionEntryLba, Bytes, Entries))) {
      for (Entry = 0; Entry < Gpt->NumberOfEntries; Entry++) {
        UINT8 Bcb[512];
        if (!GptNameIsMisc (&Entries[Entry])) {
          continue;
        }
        ZeroMem (Bcb, sizeof (Bcb));
        AsciiStrCpyS ((CHAR8 *)Bcb, 32, "boot-fastboot");
        Print (L"DARWINBOOT: misc at LBA %lx, writing boot-fastboot\n", (UINT64)Entries[Entry].First);
        Status = Disk->WriteBlocks (Disk, Disk->Media->MediaId, Entries[Entry].First, sizeof (Bcb), Bcb);
        if (!EFI_ERROR (Status)) {
          Disk->FlushBlocks (Disk);
          Print (L"DARWINBOOT: resetting to fastboot\n");
          gRT->ResetSystem (EfiResetCold, EFI_SUCCESS, 0, NULL);
          CpuDeadLoop ();
        }
      }
    }
    FreePool (Entries);
  }
  FreePool (Handles);
  return EFI_NOT_FOUND;
}

EFI_STATUS
EFIAPI
Boot ('''

old = '''EFI_STATUS
EFIAPI
Boot ('''
assert old in t, 'Boot signature'
t = t.replace(old, helper, 1)

# trigger: a marker file next to the kernel in the payload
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
print('RebootToFastboot + marker trigger added')
PY
grep -n 'RebootToFastboot\|fastboot marker' "$F" | head -6
echo "DARWINBOOT_FASTBOOT_DONE"
