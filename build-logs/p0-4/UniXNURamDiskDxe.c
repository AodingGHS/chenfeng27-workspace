/** @file
  Publish the FAT initrd from a Mu-Silicium FDT handoff as a read-only block
  device, recording every stage into the P0-4 diagnostic trace.

  The original flow is unchanged: each step only writes state into mDiag before
  its existing return.  Nothing is called twice, nothing is mounted again, and
  the trace is exposed read-only through gUniXNUDiagProtocolGuid.

  SPDX-License-Identifier: BSD-2-Clause
**/

#include <Uefi.h>
#include <Library/BaseLib.h>
#include <Library/BaseMemoryLib.h>
#include <Library/DebugLib.h>
#include <Library/FdtLib.h>
#include <Library/HobLib.h>
#include <Library/MemoryAllocationLib.h>
#include <Library/UefiBootServicesTableLib.h>
#include <Protocol/BlockIo.h>
#include <Protocol/DevicePath.h>
#include <Protocol/Decompress.h>
#include <Protocol/UniXNUDiag.h>

// Mu-Silicium SEC stores the incoming x0 value in this HOB as a UINT64.
STATIC CONST EFI_GUID mEntryArgHobGuid = {
  0xDAEE82E6, 0x8090, 0x4E72, { 0xBF, 0xB9, 0x78, 0xC1, 0x3C, 0xD4, 0xE3, 0x59 }
};

STATIC
UINT64
ReadCells (
  IN CONST VOID  *Data,
  IN UINT32      Cells
  )
{
  if (Cells == 2) {
    return Fdt64ToCpu (ReadUnaligned64 (Data));
  }

  return Fdt32ToCpu (ReadUnaligned32 (Data));
}

#define RAM_BLOCK_SIZE  512

#pragma pack(1)
typedef struct {
  VENDOR_DEVICE_PATH          Vendor;
  EFI_DEVICE_PATH_PROTOCOL    End;
} RAM_BLOCK_DEVICE_PATH;
#pragma pack()

STATIC RAM_BLOCK_DEVICE_PATH  mDevicePath = {
  {
    { HARDWARE_DEVICE_PATH, HW_VENDOR_DP, { (UINT8)sizeof (VENDOR_DEVICE_PATH), (UINT8)(sizeof (VENDOR_DEVICE_PATH) >> 8) } },
    { 0xA9C6827C, 0x1BD8, 0x410C, { 0x88, 0x5A, 0xC4, 0x65, 0x00, 0xF7, 0xD8, 0x36 } }
  },
  { END_DEVICE_PATH_TYPE, END_ENTIRE_DEVICE_PATH_SUBTYPE, { sizeof (EFI_DEVICE_PATH_PROTOCOL), 0 } }
};

STATIC UINT8                    *mRamBase;
STATIC EFI_BLOCK_IO_MEDIA       mMedia;
STATIC EFI_DECOMPRESS_PROTOCOL  *mDecompress;
STATIC UINTN                    mSourceBytes;
STATIC UINT64                   mLogicalBytes;
STATIC UINT32                   mChunkCount;
STATIC UINT8                    *mChunkCache;
STATIC VOID                     *mScratch;
STATIC UINT32                   mScratchBytes;
STATIC UINT32                   mCachedChunk = MAX_UINT32;

//
// P0-4 diagnostic trace: the driver half.  Published read-only through
// gUniXNUDiagProtocolGuid; the boot manager copies it and adds the config half.
//
STATIC UNIXNU_DIAG_TRACE     mDiag;
STATIC UNIXNU_DIAG_PROTOCOL  mDiagProtocol;
STATIC EFI_HANDLE            mDiagHandle;

STATIC
VOID
DiagFail (
  IN UINT32  Stage,
  IN UINT32  Id,
  IN UINT64  Code
  )
{
  if (mDiag.FirstFailStage == 0) {
    mDiag.FirstFailStage = Stage;
    mDiag.FirstFailId    = Id;
    mDiag.FirstFailCode  = Code;
  }
}

#define PACKED_HEADER_SIZE  24
#define PACKED_CHUNK_SIZE   (1024 * 1024)

STATIC
EFI_STATUS
ReadPackedChunk (
  IN UINT32  Index
  )
{
  EFI_STATUS  Status;
  UINT32      Offset;
  UINT32      Length;
  UINT32      DestinationBytes;
  UINT32      ScratchBytes;
  UINT32      Expected;

  if (Index == mCachedChunk) {
    return EFI_SUCCESS;
  }
  if (Index >= mChunkCount) {
    DiagFail (UniXNUStageDecompress, Index, EFI_INVALID_PARAMETER);
    return EFI_INVALID_PARAMETER;
  }
  Offset = ReadUnaligned32 ((CONST UINT32 *)(mRamBase + PACKED_HEADER_SIZE + Index * 8));
  Length = ReadUnaligned32 ((CONST UINT32 *)(mRamBase + PACKED_HEADER_SIZE + Index * 8 + 4));
  if ((Offset < PACKED_HEADER_SIZE + mChunkCount * 8) || (Length < 8) ||
      ((UINT64)Offset + Length > mSourceBytes)) {
    DiagFail (UniXNUStageDecompress, Index, EFI_COMPROMISED_DATA);
    return EFI_COMPROMISED_DATA;
  }
  Status = mDecompress->GetInfo (mDecompress, mRamBase + Offset, Length,
                               &DestinationBytes, &ScratchBytes);
  Expected = (UINT32)MIN ((UINT64)PACKED_CHUNK_SIZE, mLogicalBytes - (UINT64)Index * PACKED_CHUNK_SIZE);
  //
  // Record the original GetInfo result once, at the first chunk; later chunks
  // only need the first failure.
  //
  if (Index == 0) {
    mDiag.GetInfoState    = EFI_ERROR (Status) || (DestinationBytes != Expected) ? UniXNUStateFail : UniXNUStateOk;
    mDiag.GetInfoStatus   = Status;
    mDiag.GetInfoExpected = Expected;
    mDiag.GetInfoActual   = DestinationBytes;
  }
  if (EFI_ERROR (Status) || (DestinationBytes != Expected)) {
    if (Index == 0) {
      DiagFail (UniXNUStageGetInfo, Index, Status);
    } else {
      DiagFail (UniXNUStageGetInfo, Index, (UINT64)DestinationBytes);
    }
    return EFI_COMPROMISED_DATA;
  }
  if (ScratchBytes > mScratchBytes) {
    if (mScratch != NULL) {
      FreePool (mScratch);
    }
    mScratch = AllocatePool (ScratchBytes);
    mScratchBytes = mScratch == NULL ? 0 : ScratchBytes;
    if (mScratch == NULL) {
      mDiag.ScratchState = UniXNUStateFail;
      mDiag.ScratchStatus = (UINT64)ScratchBytes;
      DiagFail (UniXNUStageScratch, Index, (UINT64)ScratchBytes);
      return EFI_OUT_OF_RESOURCES;
    }
  }
  if (Index == 0) {
    mDiag.ScratchState  = UniXNUStateOk;
    mDiag.ScratchStatus = 0;
    mDiag.ScratchBytes  = mScratchBytes;
  }
  Status = mDecompress->Decompress (mDecompress, mRamBase + Offset, Length,
                                  mChunkCache, DestinationBytes, mScratch, ScratchBytes);
  if (Index == 0) {
    mDiag.DecompressState  = EFI_ERROR (Status) ? UniXNUStateFail : UniXNUStateOk;
    mDiag.DecompressStatus = Status;
  }
  if (!EFI_ERROR (Status)) {
    if (Index == 0) {
      mDiag.FirstFailChunk = 0;
    }
    mCachedChunk = Index;
  } else {
    DiagFail (UniXNUStageDecompress, Index, Status);
  }
  return Status;
}

STATIC
EFI_STATUS
RamBlockReset (
  IN EFI_BLOCK_IO_PROTOCOL  *This,
  IN BOOLEAN                 ExtendedVerification
  )
{
  return EFI_SUCCESS;
}

STATIC
EFI_STATUS
RamBlockRead (
  IN EFI_BLOCK_IO_PROTOCOL  *This,
  IN UINT32                  MediaId,
  IN EFI_LBA                 Lba,
  IN UINTN                   BufferSize,
  OUT VOID                  *Buffer
  )
{
  UINTN  Copied;

  if (Buffer == NULL) {
    return EFI_INVALID_PARAMETER;
  }
  if ((BufferSize % RAM_BLOCK_SIZE) != 0) {
    return EFI_BAD_BUFFER_SIZE;
  }
  if ((Lba > mMedia.LastBlock) || ((BufferSize / RAM_BLOCK_SIZE) > (mMedia.LastBlock + 1 - Lba))) {
    return EFI_INVALID_PARAMETER;
  }

  if (CompareMem (mRamBase, "UNXNFAT1", 8) == 0) {
    Copied = 0;
    while (Copied < BufferSize) {
      UINT64  Position = (UINT64)Lba * RAM_BLOCK_SIZE + Copied;
      UINT32  Index = (UINT32)(Position / PACKED_CHUNK_SIZE);
      UINTN   Offset = (UINTN)(Position % PACKED_CHUNK_SIZE);
      UINTN   Bytes = MIN (BufferSize - Copied, (UINTN)PACKED_CHUNK_SIZE - Offset);
      EFI_STATUS  Status = ReadPackedChunk (Index);

      if (EFI_ERROR (Status)) {
        return Status;
      }
      CopyMem ((UINT8 *)Buffer + Copied, mChunkCache + Offset, Bytes);
      Copied += Bytes;
    }
  } else {
    CopyMem (Buffer, mRamBase + Lba * RAM_BLOCK_SIZE, BufferSize);
  }

  return EFI_SUCCESS;
}

STATIC
EFI_STATUS
RamBlockWrite (
  IN EFI_BLOCK_IO_PROTOCOL  *This,
  IN UINT32                  MediaId,
  IN EFI_LBA                 Lba,
  IN UINTN                   BufferSize,
  IN CONST VOID             *Buffer
  )
{
  return EFI_WRITE_PROTECTED;
}

STATIC
EFI_STATUS
RamBlockFlush (
  IN EFI_BLOCK_IO_PROTOCOL  *This
  )
{
  return EFI_SUCCESS;
}

STATIC EFI_BLOCK_IO_PROTOCOL  mBlockIo = {
  EFI_BLOCK_IO_PROTOCOL_REVISION,
  &mMedia,
  RamBlockReset,
  RamBlockRead,
  RamBlockWrite,
  RamBlockFlush
};

STATIC
VOID
PublishInitrd (
  IN CONST VOID  *Fdt
  )
{
  EFI_STATUS  Status;
  INT32       Chosen;
  CONST VOID  *StartProp;
  CONST VOID  *EndProp;
  INT32       StartLength;
  INT32       EndLength;
  UINT64      Start;
  UINT64      End;
  EFI_HANDLE  Handle;
  UINT32      Index;

  Chosen = FdtPathOffset (Fdt, "/chosen");
  if (Chosen < 0) {
    mDiag.ChosenState = UniXNUStateFail;
    DiagFail (UniXNUStageChosen, 0, (UINT64)Chosen);
    DEBUG ((DEBUG_ERROR, "UNIXNURAMDISK: no /chosen\n"));
    return;
  }

  mDiag.ChosenState  = UniXNUStateOk;
  mDiag.ChosenOffset = (UINT32)Chosen;

  StartProp = FdtGetProp (Fdt, Chosen, "linux,initrd-start", &StartLength);
  EndProp   = FdtGetProp (Fdt, Chosen, "linux,initrd-end", &EndLength);
  if ((StartProp == NULL) || (EndProp == NULL) ||
      ((StartLength != 4) && (StartLength != 8)) || ((EndLength != 4) && (EndLength != 8)))
  {
    mDiag.InitrdState = UniXNUStateFail;
    DiagFail (UniXNUStageInitrd, 1, EFI_NOT_FOUND);
    DEBUG ((DEBUG_ERROR, "UNIXNURAMDISK: no initrd in /chosen\n"));
    return;
  }

  Start = ReadCells (StartProp, StartLength / 4);
  End   = ReadCells (EndProp, EndLength / 4);
  mDiag.InitrdStart = Start;
  mDiag.InitrdEnd   = End;
  if (End <= Start) {
    mDiag.InitrdState = UniXNUStateFail;
    DiagFail (UniXNUStageInitrd, 2, End);
    DEBUG ((DEBUG_ERROR, "UNIXNURAMDISK: empty initrd 0x%lx-0x%lx\n", Start, End));
    return;
  }

  mDiag.InitrdState = UniXNUStateOk;
  mDiag.InitrdBytes = End - Start;
  //
  // Only read the first bytes once the range is known to be non-empty.
  //
  mDiag.HeadState = UniXNUStateOk;
  for (Index = 0; Index < 16; Index++) {
    mDiag.Head[Index] = (End - Start) > Index ? *((CONST UINT8 *)(UINTN)Start + Index) : 0;
  }

  mRamBase = (UINT8 *)(UINTN)Start;
  mSourceBytes = (UINTN)(End - Start);
  mLogicalBytes = End - Start;
  mDiag.FormatKind = UniXNUFormatRaw;
  mDiag.FormatState = UniXNUStateOk;
  mDiag.GeometryState = UniXNUStateSkipped;
  if ((mSourceBytes >= PACKED_HEADER_SIZE) && (CompareMem (mRamBase, "UNXNFAT1", 8) == 0)) {
    UINT32 ChunkSize = ReadUnaligned32 ((CONST UINT32 *)(mRamBase + 16));
    mLogicalBytes = ReadUnaligned64 ((CONST UINT64 *)(mRamBase + 8));
    mChunkCount = ReadUnaligned32 ((CONST UINT32 *)(mRamBase + 20));
    mDiag.FormatKind  = UniXNUFormatPacked;
    mDiag.LogicalBytes = mLogicalBytes;
    mDiag.ChunkBytes   = ChunkSize;
    mDiag.ChunkCount   = mChunkCount;
    if ((ChunkSize != PACKED_CHUNK_SIZE) || (mLogicalBytes == 0) ||
        (mLogicalBytes > 1024ULL * 1024 * 1024) || ((mLogicalBytes % RAM_BLOCK_SIZE) != 0) ||
        (mChunkCount != (mLogicalBytes + PACKED_CHUNK_SIZE - 1) / PACKED_CHUNK_SIZE) ||
        ((UINT64)PACKED_HEADER_SIZE + (UINT64)mChunkCount * 8 > mSourceBytes)) {
      mDiag.GeometryState = UniXNUStateFail;
      DiagFail (UniXNUStageFormat, 0, mSourceBytes);
      DEBUG ((DEBUG_ERROR, "UNIXNURAMDISK: invalid packed geometry\n"));
      return;
    }
    mDiag.GeometryState = UniXNUStateOk;
    Status = gBS->LocateProtocol (&gEfiDecompressProtocolGuid, NULL, (VOID **)&mDecompress);
    mDiag.LocateState  = EFI_ERROR (Status) ? UniXNUStateFail : UniXNUStateOk;
    mDiag.LocateStatus = Status;
    if (EFI_ERROR (Status)) {
      DiagFail (UniXNUStageLocate, 0, Status);
      DEBUG ((DEBUG_ERROR, "UNIXNURAMDISK: decompressor %r\n", Status));
      return;
    }
    mDiag.CacheState = UniXNUStateNotRun;
    mChunkCache = AllocatePool (PACKED_CHUNK_SIZE);
    mDiag.CacheState  = mChunkCache == NULL ? UniXNUStateFail : UniXNUStateOk;
    mDiag.CacheStatus = mChunkCache == NULL ? 0x8000000000000009ULL : 0;
    if (mChunkCache == NULL) {
      DiagFail (UniXNUStageCache, 0, 0x8000000000000009ULL);
      return;
    }
    Status = ReadPackedChunk (0);
    if (EFI_ERROR (Status)) {
      DEBUG ((DEBUG_ERROR, "UNIXNURAMDISK: first packed chunk %r\n", Status));
      return;
    }
    DEBUG ((DEBUG_ERROR, "UNIXNURAMDISK: packed %lu decoded %lu chunks %u\n",
            (UINT64)mSourceBytes, mLogicalBytes, mChunkCount));
  }

  //
  // The bootloader does not always end the initrd on a sector boundary: the
  // nubia NX769J hands over an end address whose low bits are 0x430. Round the
  // published length up instead of refusing the ramdisk; the bytes between the
  // real end and the rounded end are inside the RAM the bootloader reserved for
  // the initrd, and the volume is read-only.
  //
  if ((mLogicalBytes % RAM_BLOCK_SIZE) != 0) {
    UINT64  Rounded = (mLogicalBytes + RAM_BLOCK_SIZE - 1) / RAM_BLOCK_SIZE * RAM_BLOCK_SIZE;
    DEBUG ((DEBUG_WARN, "UNIXNURAMDISK: initrd 0x%lx-0x%lx rounded to 0x%lx bytes\n", Start, End, Rounded));
    mLogicalBytes = Rounded;
  }

  mRamBase                = (UINT8 *)(UINTN)Start;
  mMedia.MediaId          = 1;
  mMedia.RemovableMedia   = FALSE;
  mMedia.MediaPresent     = TRUE;
  mMedia.LogicalPartition = FALSE;
  mMedia.ReadOnly         = TRUE;
  mMedia.WriteCaching     = FALSE;
  mMedia.BlockSize        = RAM_BLOCK_SIZE;
  mMedia.IoAlign          = 1;
  mMedia.LastBlock        = mLogicalBytes / RAM_BLOCK_SIZE - 1;

  Handle = NULL;
  Status = gBS->InstallMultipleProtocolInterfaces (
                  &Handle,
                  &gEfiDevicePathProtocolGuid,
                  &mDevicePath,
                  &gEfiBlockIoProtocolGuid,
                  &mBlockIo,
                  NULL
                  );
  mDiag.BlockIoState  = EFI_ERROR (Status) ? UniXNUStateFail : UniXNUStateOk;
  mDiag.BlockIoStatus = Status;
  mDiag.LastBlock     = mMedia.LastBlock;
  if (EFI_ERROR (Status)) {
    DiagFail (UniXNUStageBlockIo, 0, Status);
  }
  DEBUG ((DEBUG_ERROR, "UNIXNURAMDISK: initrd block device 0x%lx size 0x%lx %r\n", Start, End - Start, Status));
}

EFI_STATUS
EFIAPI
UniXNURamDiskDxeEntry (
  IN EFI_HANDLE        ImageHandle,
  IN EFI_SYSTEM_TABLE  *SystemTable
  )
{
  EFI_HOB_GUID_TYPE  *Hob;
  UINT64             Dtb;
  EFI_STATUS         Status;

  //
  // Publish the trace before anything can fail, so the boot manager can tell
  // "driver ran and failed early" from "driver never ran" (NO TRACE).
  //
  ZeroMem (&mDiag, sizeof (mDiag));
  mDiag.Signature    = UNIXNU_DIAG_SIGNATURE;
  mDiag.Revision     = UNIXNU_DIAG_REVISION;
  mDiag.BuildId      = 20261214;
  mDiag.TracePresent = 1;
  mDiag.Truncated    = 0;

  mDiagProtocol.Signature = UNIXNU_DIAG_SIGNATURE;
  mDiagProtocol.Revision  = UNIXNU_DIAG_REVISION;
  mDiagProtocol.Trace     = &mDiag;
  mDiagHandle             = NULL;
  Status = gBS->InstallMultipleProtocolInterfaces (
                  &mDiagHandle,
                  &gUniXNUDiagProtocolGuid,
                  &mDiagProtocol,
                  NULL
                  );
  if (EFI_ERROR (Status)) {
    DEBUG ((DEBUG_ERROR, "UNIXNURAMDISK: diag protocol %r (continuing)\n", Status));
  }

  Hob = GetFirstGuidHob (&mEntryArgHobGuid);
  if (Hob == NULL) {
    mDiag.HobState = UniXNUStateFail;
    DiagFail (UniXNUStageHob, 0, 0);
    DEBUG ((DEBUG_ERROR, "UNIXNURAMDISK: no entry argument HOB\n"));
    return EFI_SUCCESS;
  }

  mDiag.HobState = UniXNUStateOk;
  mDiag.HobBytes = (UINT32)GET_GUID_HOB_DATA_SIZE (Hob);
  if (GET_GUID_HOB_DATA_SIZE (Hob) < sizeof (UINT64)) {
    mDiag.HobState = UniXNUStateFail;
    DiagFail (UniXNUStageHob, 1, EFI_COMPROMISED_DATA);
    return EFI_COMPROMISED_DATA;
  }

  Dtb = ReadUnaligned64 (GET_GUID_HOB_DATA (Hob));
  mDiag.HobX0   = Dtb;
  mDiag.FdtAddr = (Dtb & 3) ? 0 : Dtb;
  mDiag.FdtSize = 0;
  mDiag.FdtHeaderOk = 1;
  mDiag.FdtState = UniXNUStateUnknown;
  if ((Dtb == 0) || ((Dtb & 3) != 0) || (FdtCheckHeader ((VOID *)(UINTN)Dtb) != 0)) {
    mDiag.FdtState = UniXNUStateFail;
    DiagFail (UniXNUStageFdt, 0, Dtb);
    DEBUG ((DEBUG_ERROR, "UNIXNURAMDISK: x0 0x%lx is not a device tree\n", Dtb));
    return EFI_SUCCESS;
  } else {
    mDiag.FdtState = UniXNUStateOk;
    mDiag.FdtSize  = (UINT32)FdtTotalSize ((VOID *)(UINTN)Dtb);
  }
  {
    DEBUG ((DEBUG_ERROR, "UNIXNURAMDISK: device tree at 0x%lx, %u bytes\n", Dtb, (UINT32)FdtTotalSize ((VOID *)(UINTN)Dtb)));
  }

  PublishInitrd ((CONST VOID *)(UINTN)Dtb);

  return EFI_SUCCESS;
}
