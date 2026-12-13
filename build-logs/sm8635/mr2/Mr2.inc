#include "BootVideo.h"
STATIC
EFI_STATUS
GetMap (EFI_MEMORY_DESCRIPTOR **Map, UINTN *Capacity, UINTN *Size, UINTN *Key, UINTN *Stride)
{
  EFI_STATUS Status;
  UINT32     Version;
  UINTN      Attempt;

  for (Attempt = 0; Attempt < 3; Attempt++) {
    *Size = *Capacity;
    Status = gBS->GetMemoryMap (Size, *Map, Key, Stride, &Version);
    if (Status != EFI_BUFFER_TOO_SMALL) { return Status; }
    if (*Map != NULL) { FreePool (*Map); }
    *Capacity = *Size + 48 * sizeof (EFI_MEMORY_DESCRIPTOR);
    *Map = AllocatePool (*Capacity);
    if (*Map == NULL) { return EFI_OUT_OF_RESOURCES; }
  }
  return EFI_OUT_OF_RESOURCES;
}

#include "DiagFont.h"
STATIC CONST UINT64 mDiagFont[] = GLYPH_FONT;

STATIC
VOID
DiagDraw (CONST CHAR16 *Text, UINTN Row)
{
  EFI_GRAPHICS_OUTPUT_PROTOCOL *Gop;
  UINT64                       Video[6];
  UINTN                        Scale = 4, X = 0, Y, Index, Gx, Gy, Dx, Dy, Cell, Line;
  UINT32                       *Fb;
  UINT64                       Glyph, Data;
  CHAR16                       Ch;

  if (EFI_ERROR (gBS->LocateProtocol (&gEfiGraphicsOutputProtocolGuid, NULL, (VOID **)&Gop)) ||
      EFI_ERROR (DarwinBootVideoFromGop (Gop, Video))) { return; }
  Cell = 6 * Scale;
  Line = 14 * Scale;
  Y = Video[4] / 4 + Row * Line;
  Fb = (UINT32 *)(UINTN)Video[0];
  for (Index = 0; Text[Index] != 0; Index++) {
    Ch = Text[Index];
    if ((Ch < 32) || (Ch > 126)) { continue; }
    if (X + Cell > Video[3]) { X = 0; Y += Line; }
    if (Y + Line > Video[4]) { return; }
    Glyph = mDiagFont[Ch - 32];
    for (Gy = 0; Gy < 14 * Scale; Gy++) {
      for (Gx = 0; Gx < Cell; Gx++) {
        Fb[(Y + Gy) * (Video[2] / 4) + X + Gx] = 0xFF000000;
      }
    }
    for (Gy = 0; Gy < 12; Gy++) {
      Data = (Gy < 6) ? ((Glyph >> 32) >> (Gy * 5)) : ((Glyph & 0xFFFFFFFFULL) >> ((Gy - 6) * 5));
      for (Gx = 0; Gx < 5; Gx++) {
        if ((Data >> Gx) & 1) {
          for (Dy = 0; Dy < Scale; Dy++) {
            for (Dx = 0; Dx < Scale; Dx++) {
              Fb[(Y + Gy * Scale + Dy) * (Video[2] / 4) + X + Gx * Scale + Dx] = 0xFFFFFFFF;
            }
          }
        }
      }
    }
    X += Cell;
  }
}

// Snapshot early in the loader callback. Never dereference addresses from the map.
#include "MemoryReviewRows.inc"

typedef struct {
  UINT64 Covered;
  UINT64 Conventional;
  UINT64 Runtime;
  UINT32 Types;
} MR_COUNTS;

STATIC
BOOLEAN
MrInspect (CONST UINT8 *Map, UINTN Size, UINTN Stride, MR_COUNTS *Totals)
{
  UINTN I, J;
  EFI_MEMORY_DESCRIPTOR D, Previous;
  UINT64 End, Start, Stop;
  if (!Map || !Size || Stride < sizeof (D) || Size % Stride || Size / Stride > 4096) {
    return FALSE;
  }
  ZeroMem (Totals, sizeof (MR_COUNTS) * MR_COUNT);
  for (I = 0; I < Size; I += Stride) {
    CopyMem (&D, Map + I, sizeof (D));
    if ((D.PhysicalStart & 4095) || !D.NumberOfPages ||
        (D.NumberOfPages > (MAX_UINT64 - D.PhysicalStart) / 4096)) {
      return FALSE;
    }
    End = D.PhysicalStart + D.NumberOfPages * 4096;
    for (J = 0; J < I; J += Stride) {
      CopyMem (&Previous, Map + J, sizeof (Previous));
      if (D.PhysicalStart < Previous.PhysicalStart + Previous.NumberOfPages * 4096 &&
          Previous.PhysicalStart < End) { return FALSE; }
    }
    for (J = 0; J < MR_COUNT; ++J) {
      Start = MAX (D.PhysicalStart, mMrRows[J][0]);
      Stop = MIN (End, mMrRows[J][1]);
      if (Start >= Stop) { continue; }
      Totals[J].Covered += Stop - Start;
      if (D.Type == EfiConventionalMemory) { Totals[J].Conventional += Stop - Start; }
      if (D.Attribute & EFI_MEMORY_RUNTIME) { Totals[J].Runtime += Stop - Start; }
      Totals[J].Types |= (UINT32)1 << MIN (D.Type, 31U);
    }
  }
  return TRUE;
}

#ifndef MR_HOST
STATIC
VOID
MrScreen (UINTN Row, CONST CHAR16 *Text)
{
  CHAR16 Line[51];
  UINTN I;
  for (I = 0; I < 50 && Text[I]; ++I) { Line[I] = Text[I]; }
  while (I < 50) { Line[I++] = L' '; }
  Line[50] = 0;
  DiagDraw (Line, Row);
}

STATIC
VOID
MrShow (VOID)
{
  EFI_MEMORY_DESCRIPTOR *Map = NULL;
  UINTN Capacity = 0, Size = 0, Key = 0, Stride = 0;
  UINTN I, Row = 0, Extra = 0;
  UINT64 ExtraBytes = 0;
  MR_COUNTS Counts[MR_COUNT];
  CHAR16 Text[80];
  EFI_STATUS Status;

  Print (L"MR2 CHENFENG - EFI MEMORY CHECK ONLY\n");
  Status = GetMap (&Map, &Capacity, &Size, &Key, &Stride);
  if (EFI_ERROR (Status) || !MrInspect ((CONST UINT8 *)Map, Size, Stride, Counts)) {
    if (Map != NULL) { FreePool (Map); }
    Print (L"MR2 INVALID MAP %r\n", Status);
    MrScreen (0, L"MR2 INVALID MAP - PHOTO NOW");
    return;
  }
  FreePool (Map);
  for (I = MR_VISIBLE; I < MR_COUNT; ++I) {
    if (Counts[I].Conventional) {
      Extra++;
      ExtraBytes += Counts[I].Conventional;
    }
  }
  UnicodeSPrint (Text, sizeof (Text), L"MR2 CHENFENG  EFI rows=%u stride=%u", (UINT32)(Size / Stride), (UINT32)Stride);
  MrScreen (Row++, Text);
  MrScreen (Row++, L"PRE-KERNEL / KiB decimal / type mask hex");
  MrScreen (Row++, L"ID NAME       TOTAL   COVER   TYPE7   MASK   RT");
  for (I = 0; I < MR_VISIBLE; ++I) {
    UnicodeSPrint (Text, sizeof (Text), L"%02u %-8s %7u %7u %7u %6x %3u",
                  (UINT32)(I+1), mMrNames[I],
                  (UINT32)((mMrRows[I][1] - mMrRows[I][0]) / 1024),
                  (UINT32)(Counts[I].Covered / 1024),
                  (UINT32)(Counts[I].Conventional / 1024),
                  Counts[I].Types, (UINT32)(Counts[I].Runtime != 0));
    MrScreen (Row++, Text);
  }
  UnicodeSPrint (Text, sizeof (Text), L"Other fixed TYPE7 hits=%u bytes=%lu", (UINT32)Extra, ExtraBytes);
  MrScreen (Row++, Text);
  MrScreen (Row++, L"COVER=EFI described   TYPE7=conventional");
  MrScreen (Row++, L"RT=runtime flag   0 cover=unknown");
  MrScreen (Row++, L"OLD-XNU is a historical window only");
  MrScreen (Row++, L"MR2 END - PHOTO FULL TABLE - MENU IN 120s");
}
#endif
