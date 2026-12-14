/** @file
  Render a UNIXNU_DIAG_TRACE into one screen of ASCII lines (P0-4).

  Deliberately free of GOP, boot services and EDK II library calls so the same
  code runs in the firmware and in a host unit test.

  SPDX-License-Identifier: BSD-2-Clause-Patent
**/

#include <Uefi.h>
#include <Library/BaseLib.h>
#include "UniXNUDiag.h"


typedef struct {
  CHAR16  *Line;
  UINTN   Pos;
} LINE;

STATIC
VOID
LineReset (
  IN OUT LINE  *L
  )
{
  L->Pos = 0;
  if (L->Line != NULL) {
    L->Line[0] = L'\0';
  }
}

STATIC
VOID
PutText (
  IN OUT LINE        *L,
  IN     CONST CHAR8 *Text
  )
{
  while ((*Text != '\0') && (L->Pos + 1 < UNIXNU_DIAG_LINE_MAX)) {
    L->Line[L->Pos++] = (CHAR16)(UINT8)*Text++;
    L->Line[L->Pos]   = L'\0';
  }
}

STATIC
VOID
PutDec (
  IN OUT LINE    *L,
  IN     UINT64  Value
  )
{
  CHAR8  Buf[24];
  UINTN  Pos = 0;

  if (Value == 0) {
    PutText (L, "0");
    return;
  }
  while (Value != 0 && Pos < sizeof (Buf) - 1) {
    Buf[Pos++] = (CHAR8)('0' + (Value % 10));
    Value     /= 10;
  }
  while (Pos > 0) {
    if (L->Pos + 1 >= UNIXNU_DIAG_LINE_MAX) {
      return;
    }
    L->Line[L->Pos++] = (CHAR16)Buf[--Pos];
    L->Line[L->Pos]   = L'\0';
  }
}

STATIC
VOID
PutHex (
  IN OUT LINE    *L,
  IN     UINT64  Value,
  IN     UINTN   Digits
  )
{
  static CONST CHAR8  Hex[] = "0123456789abcdef";
  UINTN               Index;

  if (L->Pos + 1 >= UNIXNU_DIAG_LINE_MAX) {
    return;
  }
  L->Line[L->Pos++] = L'0';
  L->Line[L->Pos++] = L'x';
  L->Line[L->Pos]   = L'\0';
  for (Index = Digits; Index > 0; Index--) {
    if (L->Pos + 1 >= UNIXNU_DIAG_LINE_MAX) {
      return;
    }
    L->Line[L->Pos++] = (CHAR16)Hex[(Value >> ((Index - 1) * 4)) & 0xF];
    L->Line[L->Pos]   = L'\0';
  }
}

STATIC
CONST CHAR8 *
StateName (
  IN UINT32  State
  )
{
  switch (State) {
    case UniXNUStateOk:
      return "OK";
    case UniXNUStateFail:
      return "FAIL";
    case UniXNUStateSkipped:
      return "SKIP";
    case UniXNUStateUnknown:
      return "?";
    case UniXNUStateNotRun:
    default:
      return "-";
  }
}

STATIC
VOID
PutState (
  IN OUT LINE    *L,
  IN     UINT32  State
  )
{
  PutText (L, StateName (State));
}

STATIC
VOID
PutLabel (
  IN OUT LINE        *L,
  IN     CONST CHAR8 *Label
  )
{
  UINTN  Index = 0;

  while ((Label[Index] != '\0') && (L->Pos + 1 < 12)) {
    L->Line[L->Pos++] = (CHAR16)(UINT8)Label[Index++];
    L->Line[L->Pos]   = L'\0';
  }
  while (L->Pos < 12) {
    L->Line[L->Pos++] = L' ';
    L->Line[L->Pos]   = L'\0';
  }
}

STATIC
VOID
PutStatus (
  IN OUT LINE    *L,
  IN     UINT64  Status
  )
{
  PutText (L, " st=");
  PutDec (L, Status);
}

STATIC
CONST CHAR8 *
SourceName (
  IN UINT32  Kind
  )
{
  switch (Kind) {
    case UniXNUConfigSourceExternal:
      return "external";
    case UniXNUConfigSourceBuiltin:
      return "builtin";
    default:
      return "none";
  }
}

UINTN
UniXNUDiagFormat (
  IN  CONST UNIXNU_DIAG_TRACE  *Trace,
  OUT CHAR16                   Lines[UNIXNU_DIAG_LINES][UNIXNU_DIAG_LINE_MAX]
  )
{
  LINE   L;
  UINTN  Index;
  UINTN  Count = 0;

  for (Index = 0; Index < UNIXNU_DIAG_LINES; Index++) {
    Lines[Index][0] = L'\0';
  }

  // Title, build id, separator.
  L.Line = Lines[Count++];
  LineReset (&L);
  PutText (&L, "CHENFENG P0-4 DIAG");
  L.Line = Lines[Count++];
  LineReset (&L);
  PutText (&L, "BUILD ");
  PutDec (&L, (Trace != NULL) ? Trace->BuildId : 0);
  L.Line = Lines[Count++];
  LineReset (&L);
  PutText (&L, "----------------------------");

  if ((Trace == NULL) || (Trace->TracePresent == 0)) {
    //
    // No protocol: the ramdisk driver did not publish a trace.  Do not infer
    // that the driver failed - say NO TRACE and show nothing else.
    //
    L.Line = Lines[Count++];
    LineReset (&L);
    PutText (&L, "TRACE       NO TRACE");
    L.Line = Lines[Count++];
    LineReset (&L);
    PutText (&L, "  (driver did not publish)");
    L.Line = Lines[Count++];
    LineReset (&L);
    PutText (&L, "----------------------------");
    L.Line = Lines[Count++];
    LineReset (&L);
    PutText (&L, "P0-4 END");
    return Count;
  }

  // ---- entry ----
  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "ENTRY HOB");
  PutState (&L, Trace->HobState);
  if (Trace->HobState == UniXNUStateOk) {
    PutText (&L, " x0=");
    PutHex (&L, Trace->HobX0, 8);
    PutText (&L, " n=");
    PutDec (&L, Trace->HobBytes);
  }

  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "FDT");
  PutState (&L, Trace->FdtState);
  if (Trace->FdtState == UniXNUStateOk) {
    PutText (&L, " ");
    PutHex (&L, Trace->FdtAddr, 8);
    if (Trace->FdtHeaderOk == 0) {
      PutText (&L, " hdr=BAD");
    } else {
      PutText (&L, " n=");
      PutDec (&L, Trace->FdtSize);
    }
  }

  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "CHOSEN");
  PutState (&L, Trace->ChosenState);
  if (Trace->ChosenState == UniXNUStateOk) {
    PutText (&L, " off=");
    PutDec (&L, Trace->ChosenOffset);
  }

  // ---- initrd ----
  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "INITRD");
  PutState (&L, Trace->InitrdState);
  if (Trace->InitrdState == UniXNUStateOk) {
    PutText (&L, " ");
    PutHex (&L, Trace->InitrdStart, 8);
    PutText (&L, "-");
    PutHex (&L, Trace->InitrdEnd, 8);
    PutText (&L, " n=");
    PutDec (&L, Trace->InitrdBytes);
  }

  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "HEAD");
  PutState (&L, Trace->HeadState);
  if (Trace->HeadState == UniXNUStateOk) {
    PutText (&L, " ");
    for (Index = 0; Index < 8; Index++) {
      static CONST CHAR8  Hex[] = "0123456789abcdef";
      if (L.Pos + 1 < UNIXNU_DIAG_LINE_MAX) {
        L.Line[L.Pos++] = (CHAR16)Hex[(Trace->Head[Index] >> 4) & 0xF];
        L.Line[L.Pos++] = (CHAR16)Hex[Trace->Head[Index] & 0xF];
        L.Line[L.Pos]   = L'\0';
      }
    }
  }

  // ---- format ----
  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "FORMAT");
  PutState (&L, Trace->FormatState);
  if (Trace->FormatKind == UniXNUFormatPacked) {
    PutText (&L, " PACKED log=");
    PutDec (&L, Trace->LogicalBytes);
    PutText (&L, " ch=");
    PutDec (&L, Trace->ChunkCount);
  } else if (Trace->FormatKind == UniXNUFormatRaw) {
    PutText (&L, " RAW");
  } else {
    PutText (&L, " UNKNOWN");
  }
  PutText (&L, " g=");
  PutState (&L, Trace->GeometryState);

  // ---- decompress ----
  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "DECOMPRESS");
  if (Trace->FormatKind == UniXNUFormatRaw) {
    PutText (&L, "SKIP raw");
  } else {
    PutState (&L, Trace->LocateState);
    PutText (&L, " loc=");
    PutDec (&L, Trace->LocateStatus);
  }

  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "ALLOC CACHE");
  if (Trace->FormatKind == UniXNUFormatRaw) {
    PutText (&L, "SKIP raw");
  } else {
    PutState (&L, Trace->CacheState);
    PutStatus (&L, Trace->CacheStatus);
  }

  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "CHUNK 0");
  if (Trace->FormatKind == UniXNUFormatRaw) {
    PutText (&L, "SKIP raw");
  } else {
    PutState (&L, Trace->GetInfoState);
    if (Trace->GetInfoExpected != 0) {
      PutText (&L, " exp=");
      PutDec (&L, Trace->GetInfoExpected);
      PutText (&L, " act=");
      PutDec (&L, Trace->GetInfoActual);
    }
    PutText (&L, " dec=");
    PutState (&L, Trace->DecompressState);
  }

  // ---- block io ----
  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "BLOCK IO");
  PutState (&L, Trace->BlockIoState);
  if (Trace->BlockIoState == UniXNUStateOk) {
    PutText (&L, " last=");
    PutDec (&L, Trace->LastBlock);
  } else {
    PutStatus (&L, Trace->BlockIoStatus);
  }

  // ---- filesystem ----
  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "FILESYSTEM");
  PutState (&L, Trace->VolumeState);
  PutText (&L, " vols=");
  PutDec (&L, Trace->VolumesSeen);
  if (Trace->BootVolumeSeen != 0) {
    PutText (&L, " boot");
  }

  // ---- config ----
  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "CONFIG OPEN");
  PutState (&L, Trace->ReadState);
  if (Trace->ReadState == UniXNUStateOk) {
    PutText (&L, " n=");
    PutDec (&L, Trace->ReadBytes);
  } else {
    PutStatus (&L, Trace->ReadStatus);
    PutText (&L, " vst=");
    PutDec (&L, Trace->VolumeStatus);
  }

  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "TOML PARSE");
  PutState (&L, Trace->TomlState);
  if (Trace->TomlState == UniXNUStateFail) {
    PutStatus (&L, Trace->TomlStatus);
    PutText (&L, " line=");
    PutDec (&L, Trace->TomlLine);
  }

  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "CONFIG SRC");
  PutText (&L, SourceName (Trace->SourceKind));
  PutText (&L, " apply=");
  PutState (&L, Trace->ApplyState);
  PutText (&L, " ent=");
  PutDec (&L, Trace->EntryCount);

  // ---- first error ----
  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "FIRST ERROR");
  if ((Trace->FirstFailStage == 0) || (Trace->FirstFailStage == UniXNUStateNotRun)) {
    PutText (&L, "none");
  } else {
    PutText (&L, "stage=");
    PutDec (&L, Trace->FirstFailStage);
    PutText (&L, " id=");
    PutDec (&L, Trace->FirstFailId);
    PutText (&L, " st=");
    PutDec (&L, Trace->FirstFailCode);
  }

  // ---- footer ----
  L.Line = Lines[Count++];
  LineReset (&L);
  PutText (&L, "----------------------------");
  L.Line = Lines[Count++];
  LineReset (&L);
  PutText (&L, "P0-4 END");
  if (Trace->Truncated != 0) {
    PutText (&L, " (trunc)");
  }

  return Count;
}
