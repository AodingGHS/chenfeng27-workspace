#!/usr/bin/env python3
"""P0-6A: restore Ui.c from the diag2-equivalent source, then replace ONLY the
UniXNUUiShowDiagPage function with the forced-hold version."""
import pathlib

SRC = pathlib.Path('/home/sx/chenfeng-local/p04diag/package/UniXNUPkg/Library/UniXNULib/Ui.c')
DST = pathlib.Path('/home/sx/chenfeng-local/p06a.work/package/UniXNUPkg/Library/UniXNULib/Ui.c')
t = SRC.read_text()
DST.write_text(t)
print('Ui.c restored from the diag2-equivalent tree')

start = t.find('VOID\nUniXNUUiShowDiagPage (')
assert start != -1, 'page function marker not found'
assert t.count('VOID\nUniXNUUiShowDiagPage (') == 1, 'page function must be unique'

new_fn = r'''#define UNIXNU_DIAG_FORCED_MS  10000

//
// Drop every key already queued (fastboot volume keys, stale menu input).  The
// first screen must not be dismissed by them.
//
STATIC
VOID
DiagDrainKeys (
  VOID
  )
{
  EFI_INPUT_KEY  Key;

  if (gST->ConIn == NULL) {
    return;
  }

  while (!EFI_ERROR (gST->ConIn->ReadKeyStroke (gST->ConIn, &Key))) {
  }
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
  UINTN                          FooterY;

  if ((gST->ConOut != NULL) && ((Ui->Mode != UniXNUUiGraphics) || (Ui->Gop == NULL))) {
    //
    // Text console fallback: the boot manager may run without a GOP handle
    // (text mode).  Render the same page with the simple text output.
    //
    DiagDrainKeys ();
    gST->ConOut->EnableCursor (gST->ConOut, FALSE);
    gST->ConOut->ClearScreen (gST->ConOut);
    for (Index = 0; Index < Count; Index++) {
      gST->ConOut->OutputString (gST->ConOut, (CHAR16 *)Lines[Index]);
      gST->ConOut->OutputString (gST->ConOut, L"\r\n");
    }
    for (;;) {
      EFI_INPUT_KEY  Key;
      UINT32         Remaining;

      Remaining = (Seconds * 1000 > ElapsedMs) ? (UINT32)((Seconds * 1000 - ElapsedMs) / 1000) : 0;
      UnicodeSPrint (Footer, sizeof (Footer), L"\rCONTINUE IN %u s (any key)   ", Remaining);
      gST->ConOut->OutputString (gST->ConOut, Footer);
      if (Remaining == 0) {
        break;
      }
      if (ElapsedMs >= UNIXNU_DIAG_FORCED_MS) {
        if (ElapsedMs == UNIXNU_DIAG_FORCED_MS) {
          DiagDrainKeys ();
        }
        if ((gST->ConIn != NULL) && !EFI_ERROR (gST->ConIn->ReadKeyStroke (gST->ConIn, &Key))) {
          break;
        }
      }
      gBS->Stall (250000);
      ElapsedMs += 250;
    }
    gST->ConOut->OutputString (gST->ConOut, L"\r\n");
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

    if (StrStr (Lines[Index], L"FAIL") != NULL) {
      Color = Amber;
    } else if (StrStr (Lines[Index], L"OK") != NULL) {
      Color = Green;
    }
    DrawText (Ui, Left, Top + Index * LineH, Lines[Index], Scale, Color, Black, Ui->Width);
  }

  FooterY = Top + Count * LineH + LineH;
  for (;;) {
    EFI_INPUT_KEY  Key;
    UINT32         Remaining;

    Remaining = (Seconds * 1000 > ElapsedMs) ? (UINT32)((Seconds * 1000 - ElapsedMs) / 1000) : 0;
    UnicodeSPrint (Footer, sizeof (Footer), L"CONTINUE TO MENU IN %u s - PRESS ANY KEY", Remaining);
    DrawText (Ui, Left, FooterY, Footer, Scale, White, Black, Ui->Width);
    if (Remaining == 0) {
      break;
    }
    if (ElapsedMs >= UNIXNU_DIAG_FORCED_MS) {
      if (ElapsedMs == UNIXNU_DIAG_FORCED_MS) {
        DiagDrainKeys ();
      }
      if ((gST->ConIn != NULL) && !EFI_ERROR (gST->ConIn->ReadKeyStroke (gST->ConIn, &Key))) {
        break;
      }
    }
    gBS->Stall (250000);
    ElapsedMs += 250;
  }
}
'''
DST.write_text(t[:start] + new_fn)
print('page function replaced (forced 10 s hold + drain)')

# sanity
u = DST.read_text()
print('DiagDrainKeys defs:', u.count('DiagDrainKeys (\n  VOID'))
print('DiagDrainKeys calls:', u.count('DiagDrainKeys ();'))
print('FORCED_MS:', u.count('UNIXNU_DIAG_FORCED_MS'))
print('page fns:', u.count('VOID\nUniXNUUiShowDiagPage ('))
