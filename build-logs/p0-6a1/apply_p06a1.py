#!/usr/bin/env python3
"""P0-6A1: bounded key drain + page telemetry on the P0-6A baseline.

  - DiagDrainKeys caps at UNIXNU_DIAG_DRAIN_MAX reads and reports count/cap.
  - after a capped drain, a key is only accepted once the keyboard reports "no key".
  - the BUILD line carries: mode (G/T), drained count, cap flag (!).
  - exit reason is logged; the 120 s fallback to the manual menu is unconditional.
Struct v1, 20 lines, config scan, boot flow all unchanged. Build id 60601 -> 60602.
"""
import pathlib

S = pathlib.Path('/home/sx/chenfeng-local/p06a1.work')
P = S / 'package/UniXNUPkg'

# ---- build id 60601 -> 60602 ----
dri = P / 'Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c'
t = dri.read_text()
assert 'mDiag.BuildId      = 60601;' in t
dri.write_text(t.replace('mDiag.BuildId      = 60601;', 'mDiag.BuildId      = 60602;'))
print('driver BuildId -> 60602')

ren = P / 'Library/UniXNULib/DiagRender.c'
t = ren.read_text()
assert 'Trace.BuildId      = 60601;' in t
ren.write_text(t.replace('Trace.BuildId      = 60601;', 'Trace.BuildId      = 60602;'))
print('render BuildId -> 60602')

# ---- page function replacement ----
ui = P / 'Library/UniXNULib/Ui.c'
t = ui.read_text()
start = t.find('#define UNIXNU_DIAG_FORCED_MS')
assert start != -1

new_fn = r'''#define UNIXNU_DIAG_FORCED_MS  10000
#define UNIXNU_DIAG_DRAIN_MAX  32

//
// P0-6A1: the key drain is bounded.  A keyboard that keeps reporting success
// must never trap the page inside the drain loop; after the cap the page draws
// and only accepts a key once the keyboard has reported "no key" at least once.
//
STATIC UINT32   mDiagDrainTotal;
STATIC UINT32   mDiagDrainCapped;
STATIC BOOLEAN  mDiagDrainBlocked;
STATIC UINT32   mDiagPageExit;     ///< 1 = countdown, 2 = key

STATIC
UINTN
DiagDrainKeys (
  VOID
  )
{
  EFI_INPUT_KEY  Key;
  UINTN          Count = 0;

  if (gST->ConIn == NULL) {
    return 0;
  }

  while (Count < UNIXNU_DIAG_DRAIN_MAX) {
    if (EFI_ERROR (gST->ConIn->ReadKeyStroke (gST->ConIn, &Key))) {
      break;
    }
    Count++;
  }

  if (Count >= UNIXNU_DIAG_DRAIN_MAX) {
    mDiagDrainCapped  = 1;
    mDiagDrainBlocked = TRUE;
  }
  mDiagDrainTotal += (UINT32)Count;
  return Count;
}

//
// While blocked (a capped drain happened), consume input but do not act on it:
// only a failed ReadKeyStroke (no key) lifts the block.
//
STATIC
VOID
DiagPollBlocked (
  VOID
  )
{
  EFI_INPUT_KEY  Key;

  if (!mDiagDrainBlocked || (gST->ConIn == NULL)) {
    return;
  }

  if (EFI_ERROR (gST->ConIn->ReadKeyStroke (gST->ConIn, &Key))) {
    mDiagDrainBlocked = FALSE;
  }
}

STATIC
UINTN
DiagBuildLine (
  IN CONST CHAR16  Lines[][UNIXNU_DIAG_LINE_MAX],
  IN UINTN         Count
  )
{
  UINTN  Index;

  for (Index = 0; Index < Count; Index++) {
    if (StrStr (Lines[Index], L"BUILD ") != NULL) {
      return Index;
    }
  }

  return Count;
}

//
// "BUILD 60602 G k=3" / "... T k=32!" - the drained count and cap flag live on
// an existing line so the layout stays 20 lines.
//
STATIC
VOID
DiagFormatBuildLine (
  IN  CONST CHAR16  *Original,
  IN  BOOLEAN       Graphics,
  OUT CHAR16        *Out,
  IN  UINTN         OutBytes
  )
{
  UnicodeSPrint (Out, OutBytes, L"%s %c k=%u%s", Original,
                 Graphics ? L'G' : L'T', mDiagDrainTotal,
                 mDiagDrainCapped ? L"!" : L"");
}

VOID
UniXNUUiShowDiagPage (
  IN UNIXNU_UI                           *Ui,
  IN CONST CHAR16                        Lines[][UNIXNU_DIAG_LINE_MAX],
  IN UINTN                               Count,
  IN UINT32                              Seconds
  )
{
  EFI_GRAPHICS_OUTPUT_BLT_PIXEL  Black   = PIXEL (0x00, 0x00, 0x00);
  EFI_GRAPHICS_OUTPUT_BLT_PIXEL  White   = PIXEL (0xFF, 0xFF, 0xFF);
  EFI_GRAPHICS_OUTPUT_BLT_PIXEL  Green   = PIXEL (0x50, 0xE0, 0x70);
  EFI_GRAPHICS_OUTPUT_BLT_PIXEL  Amber   = PIXEL (0xF0, 0xC0, 0x40);
  UINTN                          Scale;
  UINTN                          LineH;
  UINTN                          Top;
  UINTN                          Left;
  UINTN                          Index;
  UINT32                         ElapsedMs = 0;
  CHAR16                         Footer[64];
  CHAR16                         BuildLine[UNIXNU_DIAG_LINE_MAX];
  UINTN                          FooterY;
  UINTN                          BuildIdx;
  BOOLEAN                        Graphics;

  mDiagDrainTotal   = 0;
  mDiagDrainCapped  = 0;
  mDiagDrainBlocked = FALSE;
  mDiagPageExit     = 0;
  Graphics          = (Ui != NULL) && (Ui->Mode == UniXNUUiGraphics) && (Ui->Gop != NULL);
  BuildIdx          = DiagBuildLine (Lines, Count);

  if ((gST->ConOut != NULL) && !Graphics) {
    //
    // Text console fallback: the boot manager may run without a GOP handle
    // (text mode).  Render the same page with the simple text output.
    //
    DiagDrainKeys ();
    gST->ConOut->EnableCursor (gST->ConOut, FALSE);
    gST->ConOut->ClearScreen (gST->ConOut);
    for (Index = 0; Index < Count; Index++) {
      if (Index == BuildIdx) {
        DiagFormatBuildLine (Lines[Index], FALSE, BuildLine, sizeof (BuildLine));
        gST->ConOut->OutputString (gST->ConOut, BuildLine);
      } else {
        gST->ConOut->OutputString (gST->ConOut, (CHAR16 *)Lines[Index]);
      }
      gST->ConOut->OutputString (gST->ConOut, L"\r\n");
    }
    for (;;) {
      EFI_INPUT_KEY  Key;
      UINT32         Remaining;

      Remaining = (Seconds * 1000 > ElapsedMs) ? (UINT32)((Seconds * 1000 - ElapsedMs + 999) / 1000) : 0;
      UnicodeSPrint (Footer, sizeof (Footer), L"\rCONTINUE IN %u s (any key)   ", Remaining);
      gST->ConOut->OutputString (gST->ConOut, Footer);
      if ((ElapsedMs >= (UINT32)Seconds * 1000) && (ElapsedMs >= UNIXNU_DIAG_FORCED_MS)) {
        mDiagPageExit = 1;
        break;
      }
      if (mDiagDrainBlocked) {
        DiagPollBlocked ();
      } else if (ElapsedMs >= UNIXNU_DIAG_FORCED_MS) {
        if (ElapsedMs == UNIXNU_DIAG_FORCED_MS) {
          DiagDrainKeys ();
        }
        if (!mDiagDrainBlocked && (gST->ConIn != NULL) &&
            !EFI_ERROR (gST->ConIn->ReadKeyStroke (gST->ConIn, &Key))) {
          mDiagPageExit = 2;
          break;
        }
      }
      gBS->Stall (250000);
      ElapsedMs += 250;
    }
    gST->ConOut->OutputString (gST->ConOut, L"\r\n");
    UniXNULog ("diag: page exit=%u drained=%u capped=%u", mDiagPageExit, mDiagDrainTotal, mDiagDrainCapped);
    return;
  }

  if ((Ui == NULL) || (Ui->Gop == NULL) || (Lines == NULL)) {
    return;
  }

  //
  // Fit every line plus a footer on screen; never go below scale 1.
  //
  Scale = 1;
  while ((Count + 2) * UNIXNU_GLYPH_HEIGHT * (Scale + 1) <= Ui->Height / 2) {
    Scale++;
  }
  LineH = UNIXNU_GLYPH_HEIGHT * Scale;
  Top   = LineH;
  Left  = (Ui->Width > UNIXNU_DIAG_LINE_MAX * UNIXNU_GLYPH_WIDTH * Scale)
            ? (Ui->Width - UNIXNU_DIAG_LINE_MAX * UNIXNU_GLYPH_WIDTH * Scale) / 2 : 0;

  DiagDrainKeys ();
  FillRect (Ui, 0, 0, Ui->Width, Ui->Height, Black);
  for (Index = 0; Index < Count; Index++) {
    EFI_GRAPHICS_OUTPUT_BLT_PIXEL  Color = White;
    CONST CHAR16                   *Text  = Lines[Index];

    if (StrStr (Lines[Index], L"FAIL") != NULL) {
      Color = Amber;
    } else if (StrStr (Lines[Index], L"OK") != NULL) {
      Color = Green;
    }
    if (Index == BuildIdx) {
      DiagFormatBuildLine (Lines[Index], TRUE, BuildLine, sizeof (BuildLine));
      Text = BuildLine;
    }
    DrawText (Ui, Left, Top + Index * LineH, Text, Scale, Color, Black, Ui->Width);
  }

  FooterY = Top + Count * LineH + LineH;
  for (;;) {
    EFI_INPUT_KEY  Key;
    UINT32         Remaining;

    Remaining = (Seconds * 1000 > ElapsedMs) ? (UINT32)((Seconds * 1000 - ElapsedMs + 999) / 1000) : 0;
    UnicodeSPrint (Footer, sizeof (Footer), L"CONTINUE TO MENU IN %u s - PRESS ANY KEY", Remaining);
    DrawText (Ui, Left, FooterY, Footer, Scale, White, Black, Ui->Width);
    if (BuildIdx < Count) {
      DiagFormatBuildLine (Lines[BuildIdx], TRUE, BuildLine, sizeof (BuildLine));
      DrawText (Ui, Left, Top + BuildIdx * LineH, BuildLine, Scale, White, Black, Ui->Width);
    }
    if ((ElapsedMs >= (UINT32)Seconds * 1000) && (ElapsedMs >= UNIXNU_DIAG_FORCED_MS)) {
      mDiagPageExit = 1;
      break;
    }
    if (mDiagDrainBlocked) {
      DiagPollBlocked ();
    } else if (ElapsedMs >= UNIXNU_DIAG_FORCED_MS) {
      if (ElapsedMs == UNIXNU_DIAG_FORCED_MS) {
        DiagDrainKeys ();
      }
      if (!mDiagDrainBlocked && (gST->ConIn != NULL) &&
          !EFI_ERROR (gST->ConIn->ReadKeyStroke (gST->ConIn, &Key))) {
        mDiagPageExit = 2;
        break;
      }
    }
    gBS->Stall (250000);
    ElapsedMs += 250;
  }
  UniXNULog ("diag: page exit=%u drained=%u capped=%u", mDiagPageExit, mDiagDrainTotal, mDiagDrainCapped);
}
'''
ui.write_text(t[:start] + new_fn)
print('page replaced (bounded drain + telemetry)')

u = ui.read_text()
print('DRAIN_MAX:', 'UNIXNU_DIAG_DRAIN_MAX  32' in u)
print('capped flag:', u.count('mDiagDrainCapped'))
print('exit log:', u.count('diag: page exit'))
print('build line compose:', u.count('DiagFormatBuildLine'))
