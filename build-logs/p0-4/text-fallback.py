#!/usr/bin/env python3
"""P0-4b: add a text-console fallback to the diagnostic page (the app may run in text mode)."""
import pathlib
S = pathlib.Path('/home/sx/chenfeng-local/p04diag')
Ui = S / 'package/UniXNUPkg/Library/UniXNULib/Ui.c'
t = Ui.read_text()
anchor = '''  if ((Ui == NULL) || (Ui->Gop == NULL) || (Lines == NULL)) {
    return;
  }
'''
text_fallback = '''  if ((gST->ConOut != NULL) && ((Ui->Mode != UniXNUUiGraphics) || (Ui->Gop == NULL))) {
    //
    // Text console fallback: the boot manager may run without a GOP handle
    // (text mode).  Render the same page with the simple text output.
    //
    gST->ConOut->EnableCursor (gST->ConOut, FALSE);
    gST->ConOut->ClearScreen (gST->ConOut);
    for (Index = 0; Index < Count; Index++) {
      gST->ConOut->OutputString (gST->ConOut, (CHAR16 *)Lines[Index]);
      gST->ConOut->OutputString (gST->ConOut, L"\\r\\n");
    }
    for (;;) {
      EFI_INPUT_KEY  Key;
      UINT32         Remaining;

      Remaining = (Seconds * 1000 > ElapsedMs) ? (UINT32)((Seconds * 1000 - ElapsedMs) / 1000) : 0;
      UnicodeSPrint (Footer, sizeof (Footer), L"\\rCONTINUE IN %u s (any key)   ", Remaining);
      gST->ConOut->OutputString (gST->ConOut, Footer);
      if (Remaining == 0) {
        break;
      }
      if ((gST->ConIn != NULL) && !EFI_ERROR (gST->ConIn->ReadKeyStroke (gST->ConIn, &Key))) {
        break;
      }
      gBS->Stall (250000);
      ElapsedMs += 250;
    }
    gST->ConOut->OutputString (gST->ConOut, L"\\r\\n");
    return;
  }

  if ((Ui == NULL) || (Ui->Gop == NULL) || (Lines == NULL)) {
    return;
  }
'''
if text_fallback not in t:
    t = t.replace(anchor, text_fallback, 1)
    Ui.write_text(t)
    print('text fallback added')
else:
    print('already present')

# the Countdown must stay FALSE for the diagnostic build
main = S / 'package/UniXNUPkg/Library/UniXNULib/Main.c'
m = main.read_text()
print('Countdown = FALSE present:', 'Countdown = FALSE;' in m)
