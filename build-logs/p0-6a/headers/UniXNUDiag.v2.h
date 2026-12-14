/** @file
  UniXNU cross-module diagnostic trace (P0-4).

  The ramdisk DXE driver fills the driver half and publishes it through this
  protocol; the boot manager application fills the config half and renders one
  screen before the menu.  Only the trace struct is shared - no module reads
  another module's static variables.

  SPDX-License-Identifier: BSD-2-Clause-Patent
**/

#ifndef __UNIXNU_DIAG_H__
#define __UNIXNU_DIAG_H__

#define UNIXNU_DIAG_SIGNATURE  SIGNATURE_64 ('U', 'N', 'X', 'N', 'U', 'D', 'I', 'A')
#define UNIXNU_DIAG_REVISION   0x00010000

//
// One state per stage.  "Skipped" means the branch does not apply (for example
// decompression of a raw ramdisk); "Unknown" means the stage was not observed.
//
typedef enum {
  UniXNUStateNotRun = 0,
  UniXNUStateOk,
  UniXNUStateFail,
  UniXNUStateSkipped,
  UniXNUStateUnknown,
} UNIXNU_DIAG_STATE;

typedef enum {
  UniXNUFormatUnknown = 0,
  UniXNUFormatRaw,
  UniXNUFormatPacked,
} UNIXNU_DIAG_FORMAT;

typedef enum {
  UniXNUConfigSourceNone = 0,
  UniXNUConfigSourceBuiltin,
  UniXNUConfigSourceExternal,
} UNIXNU_DIAG_CONFIG_SOURCE;


//
// Stage ordinals reported in FirstFailStage.
//
typedef enum {
  UniXNUStageEntry = 1,
  UniXNUStageHob,
  UniXNUStageFdt,
  UniXNUStageChosen,
  UniXNUStageInitrd,
  UniXNUStageFormat,
  UniXNUStageLocate,
  UniXNUStageCache,
  UniXNUStageGetInfo,
  UniXNUStageScratch,
  UniXNUStageDecompress,
  UniXNUStageBlockIo,
  UniXNUStageVolume,
  UniXNUStageConfigRead,
  UniXNUStageToml,
  UniXNUStageApply,
} UNIXNU_DIAG_STAGE;

//
// Reason codes for the first failing stage.
//
typedef enum {
  UniXNURunReasonNone = 0,
  UniXNURunReasonHobMissing,
  UniXNURunReasonHobShort,
  UniXNURunReasonFdtInvalid,
  UniXNURunReasonChosenMissing,
  UniXNURunReasonInitrdMissing,
  UniXNURunReasonInitrdEmpty,
  UniXNURunReasonGeometry,
  UniXNURunReasonLocate,
  UniXNURunReasonCache,
  UniXNURunReasonGetInfo,
  UniXNURunReasonScratch,
  UniXNURunReasonDecompress,
  UniXNURunReasonBlockIo,
  UniXNURunReasonVolume,
  UniXNURunReasonRead,
  UniXNURunReasonToml,
  UniXNURunReasonApply,
} UNIXNU_RUN_REASON;

typedef struct {
  UINT64  Signature;
  UINT32  Revision;
  UINT32  BuildId;

  // ---- entry (ramdisk driver) ----
  UINT32  HobState;
  UINT64  HobX0;
  UINT32  HobBytes;
  UINT32  FdtState;
  UINT64  FdtAddr;
  UINT32  FdtSize;
  UINT32  FdtHeaderOk;
  UINT32  ChosenState;
  UINT32  ChosenOffset;

  // ---- initrd (ramdisk driver) ----
  UINT32  InitrdState;
  UINT64  InitrdStart;
  UINT64  InitrdEnd;
  UINT64  InitrdBytes;
  UINT32  HeadState;
  UINT8   Head[16];

  // ---- format (ramdisk driver) ----
  UINT32  FormatState;
  UINT32  FormatKind;
  UINT64  LogicalBytes;
  UINT32  ChunkBytes;
  UINT32  ChunkCount;
  UINT32  GeometryState;

  // ---- decompress (ramdisk driver) ----
  UINT32  LocateState;
  UINT64  LocateStatus;
  UINT32  CacheState;
  UINT64  CacheStatus;
  UINT32  GetInfoState;
  UINT64  GetInfoStatus;
  UINT32  GetInfoExpected;
  UINT32  GetInfoActual;
  UINT32  ScratchState;
  UINT64  ScratchStatus;
  UINT32  ScratchBytes;
  UINT32  DecompressState;
  UINT64  DecompressStatus;
  UINT32  FirstFailChunk;
  UINT64  FirstFailStatus;
  UINT32  FirstFailReason;

  // ---- block IO (ramdisk driver) ----
  UINT32  BlockIoState;
  UINT64  BlockIoStatus;
  UINT64  LastBlock;

  // ---- config (boot manager application) ----
  UINT32  VolumesSeen;
  UINT32  BootVolumeSeen;
  UINT32  VolumeState;
  UINT64  VolumeStatus;
  UINT32  ReadState;
  UINT64  ReadStatus;
  UINT32  ReadBytes;
  UINT32  TomlState;
  UINT64  TomlStatus;
  UINT32  TomlLine;
  UINT32  ApplyState;
  UINT64  ApplyStatus;
  UINT32  EntryCount;
  UINT32  SourceKind;

  // ---- filesystem detail (P0-6) ----
  UINT32  RamHandleFound;   ///< our vendor DevicePath handle exists
  UINT32  RamSfs;           ///< SimpleFileSystem sits on that handle
  UINT32  SfsTotal;         ///< SimpleFileSystem volumes enumerated
  UINT32  SfsFromFv;        ///< ... whose first device-path node is media/FV
  UINT32  SfsFromBlock;     ///< ... whose first node is a hardware/messaging device
  UINT32  SfsUnknown;       ///< ... anything else

  // ---- first error summary ----
  UINT32  FirstFailStage;
  UINT32  FirstFailId;
  UINT64  FirstFailCode;

  // ---- rendered metadata ----
  UINT32  TracePresent;
  UINT32  Truncated;
} UNIXNU_DIAG_TRACE;

typedef struct {
  UINT64              Signature;
  UINT32              Revision;
  UNIXNU_DIAG_TRACE  *Trace;
} UNIXNU_DIAG_PROTOCOL;

extern EFI_GUID  gUniXNUDiagProtocolGuid;

#define UNIXNU_DIAG_LINE_MAX  56
#define UNIXNU_DIAG_LINES     22

/**
  Format the trace into display lines.  Pure formatting: no GOP, no firmware
  services, no EDK II library calls - it can be compiled and tested on the host.

  @param[in]  Trace  The merged trace (driver half + config half).  NULL means
                     the driver protocol was absent: a NO TRACE page is produced.
  @param[out] Lines  UNIXNU_DIAG_LINES strings of UNIXNU_DIAG_LINE_MAX CHAR16s.
  @return            Number of lines written.
**/
UINTN
UniXNUDiagFormat (
  IN  CONST UNIXNU_DIAG_TRACE  *Trace,
  OUT CHAR16                   Lines[UNIXNU_DIAG_LINES][UNIXNU_DIAG_LINE_MAX]
  );

#endif
