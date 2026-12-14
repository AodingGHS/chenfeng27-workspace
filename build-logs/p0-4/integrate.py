#!/usr/bin/env python3
"""P0-4: install the diagnostic integration into the staging copy."""
import pathlib
import sys

S = pathlib.Path('/home/sx/chenfeng-local/p04diag')
O = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/p0-4')

# ---------------------------------------------------------------- formatter
(S / 'package/UniXNUPkg/Library/UniXNULib/DiagFormat.c').write_text((O / 'Diag.c').read_text())

# ---------------------------------------------------------------- render
render = r'''/** @file
  P0-4 diagnostic page: copy the driver trace, merge the config half, render one
  screen before the menu countdown, then wait at least 120 seconds.

  SPDX-License-Identifier: BSD-2-Clause-Patent
**/

#include "Internal.h"
#include <Protocol/UniXNUDiag.h>

#define UNIXNU_DIAG_SECONDS  120

VOID
UniXNUDiagRender (
  IN UNIXNU_UI  *Ui
  )
{
  UNIXNU_DIAG_PROTOCOL  *Protocol = NULL;
  UNIXNU_DIAG_TRACE      Trace;
  UNIXNU_DIAG_TRACE     *ConfigTrace;
  CHAR16                 Lines[UNIXNU_DIAG_LINES][UNIXNU_DIAG_LINE_MAX];
  UINTN                  Count;

  ZeroMem (&Trace, sizeof (Trace));
  if (!EFI_ERROR (gBS->LocateProtocol (&gUniXNUDiagProtocolGuid, NULL, (VOID **)&Protocol)) &&
      (Protocol != NULL) && (Protocol->Trace != NULL))
  {
    CopyMem (&Trace, Protocol->Trace, sizeof (Trace));
    Trace.TracePresent = 1;
  } else {
    //
    // No driver trace: say NO TRACE, do not infer that the driver failed.
    //
    Trace.TracePresent = 0;
    Trace.BuildId      = 20261214;
  }

  ConfigTrace = UniXNUConfigDiagTrace ();
  if (ConfigTrace != NULL) {
    Trace.VolumesSeen     = ConfigTrace->VolumesSeen;
    Trace.BootVolumeSeen  = ConfigTrace->BootVolumeSeen;
    Trace.VolumeState     = ConfigTrace->VolumeState;
    Trace.VolumeStatus    = ConfigTrace->VolumeStatus;
    Trace.ReadState       = ConfigTrace->ReadState;
    Trace.ReadStatus      = ConfigTrace->ReadStatus;
    Trace.ReadBytes       = ConfigTrace->ReadBytes;
    Trace.TomlState       = ConfigTrace->TomlState;
    Trace.TomlStatus      = ConfigTrace->TomlStatus;
    Trace.TomlLine        = ConfigTrace->TomlLine;
    Trace.ApplyState      = ConfigTrace->ApplyState;
    Trace.ApplyStatus     = ConfigTrace->ApplyStatus;
    Trace.EntryCount      = ConfigTrace->EntryCount;
    Trace.SourceKind      = ConfigTrace->SourceKind;
    if ((Trace.FirstFailStage == 0) && (ConfigTrace->FirstFailStage != 0)) {
      Trace.FirstFailStage = ConfigTrace->FirstFailStage;
      Trace.FirstFailId    = ConfigTrace->FirstFailId;
      Trace.FirstFailCode  = ConfigTrace->FirstFailCode;
    }
  }

  Count = UniXNUDiagFormat (&Trace, Lines);
  UniXNUUiShowDiagPage (Ui, Lines, Count, UNIXNU_DIAG_SECONDS);
}
'''
(S / 'package/UniXNUPkg/Library/UniXNULib/DiagRender.c').write_text(render)

# ---------------------------------------------------------------- Ui.c page
ui_add = r'''

//
// P0-4 diagnostic page: one full-screen, high contrast list, then a countdown
// that only ends in the manual menu.
//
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
    if ((gST->ConIn != NULL) && !EFI_ERROR (gST->ConIn->ReadKeyStroke (gST->ConIn, &Key))) {
      break;
    }
    gBS->Stall (250000);
    ElapsedMs += 250;
  }
}
'''
ui = (S / 'package/UniXNUPkg/Library/UniXNULib/Ui.c').read_text()
if 'UniXNUUiShowDiagPage' not in ui:
    (S / 'package/UniXNUPkg/Library/UniXNULib/Ui.c').write_text(ui + ui_add)

# ---------------------------------------------------------------- Internal.h
intern = (S / 'package/UniXNUPkg/Library/UniXNULib/Internal.h').read_text()
if 'UniXNUDiagRender' not in intern:
    intern = intern.replace(
        '#include <Library/UniXNULib.h>',
        '#include <Library/UniXNULib.h>\n#include <Protocol/UniXNUDiag.h>')
    intern += r'''

// ---------------------------------------------------------------------------
// P0-4 diagnostic page (DiagRender.c, DiagFormat.c)
// ---------------------------------------------------------------------------
VOID
UniXNUDiagRender (
  IN UNIXNU_UI  *Ui
  );

UNIXNU_DIAG_TRACE *
UniXNUConfigDiagTrace (
  VOID
  );

VOID
UniXNUConfigDiagReset (
  VOID
  );

VOID
UniXNUUiShowDiagPage (
  IN UNIXNU_UI                           *Ui,
  IN CONST CHAR16                        Lines[][UNIXNU_DIAG_LINE_MAX],
  IN UINTN                               Count,
  IN UINT32                              Seconds
  );
'''
    (S / 'package/UniXNUPkg/Library/UniXNULib/Internal.h').write_text(intern)

# ---------------------------------------------------------------- Config.c
cfg_path = S / 'package/UniXNUPkg/Library/UniXNULib/Config.c'
cfg = cfg_path.read_text()
if 'gDiagConfig' not in cfg:
    cfg = cfg.replace('#include "Internal.h"', '#include "Internal.h"\n#include <Protocol/UniXNUDiag.h>', 1)
    cfg = cfg.replace('STATIC\nBOOLEAN\nTryVolume (', r'''STATIC UNIXNU_DIAG_TRACE  gDiagConfig;

VOID
UniXNUConfigDiagReset (
  VOID
  )
{
  ZeroMem (&gDiagConfig, sizeof (gDiagConfig));
  gDiagConfig.Signature = UNIXNU_DIAG_SIGNATURE;
  gDiagConfig.Revision  = UNIXNU_DIAG_REVISION;
}

UNIXNU_DIAG_TRACE *
UniXNUConfigDiagTrace (
  VOID
  )
{
  return &gDiagConfig;
}

STATIC
VOID
DiagConfigFail (
  IN UINT32  Stage,
  IN UINT32  Id,
  IN UINT64  Code
  )
{
  if (gDiagConfig.FirstFailStage == 0) {
    gDiagConfig.FirstFailStage = Stage;
    gDiagConfig.FirstFailId    = Id;
    gDiagConfig.FirstFailCode  = Code;
  }
}

STATIC
BOOLEAN
TryVolume (''')
    # instrument TryVolume
    cfg = cfg.replace(r'''  Status = UniXNUReadFile (Volume, (CONST CHAR16 *)PcdGetPtr (PcdUniXNUConfigPath), (VOID **)&Text, &Size);
  if (EFI_ERROR (Status)) {
    return FALSE;
  }
''', r'''  Status = UniXNUReadFile (Volume, (CONST CHAR16 *)PcdGetPtr (PcdUniXNUConfigPath), (VOID **)&Text, &Size);
  if (EFI_ERROR (Status)) {
    gDiagConfig.ReadState  = gDiagConfig.ReadState == UniXNUStateOk ? UniXNUStateOk : UniXNUStateFail;
    if (gDiagConfig.ReadStatus == 0) {
      gDiagConfig.ReadStatus = Status;
    }
    DiagConfigFail (UniXNUStageConfigRead, 0, Status);
    return FALSE;
  }

  gDiagConfig.ReadState = UniXNUStateOk;
  gDiagConfig.ReadBytes = (UINT32)Size;
''')
    cfg = cfg.replace(r'''  Status         = TomlParse (Text, Size, &Root, Error, sizeof (Error));
  FreePool (Text);
  if (EFI_ERROR (Status)) {
    ConfigError (Config, "unixnu.toml %a", Error);
    return FALSE;
  }
''', r'''  Status         = TomlParse (Text, Size, &Root, Error, sizeof (Error));
  gDiagConfig.TomlState  = EFI_ERROR (Status) ? UniXNUStateFail : UniXNUStateOk;
  gDiagConfig.TomlStatus = Status;
  gDiagConfig.TomlLine   = 0;
  if (EFI_ERROR (Status)) {
    DiagConfigFail (UniXNUStageToml, 0, Status);
  }
  FreePool (Text);
  if (EFI_ERROR (Status)) {
    ConfigError (Config, "unixnu.toml %a", Error);
    return FALSE;
  }
''')
    cfg = cfg.replace(r'''  UniXNULog ("config: loaded %s", (CONST CHAR16 *)PcdGetPtr (PcdUniXNUConfigPath));
  ApplyRoot (Config, Root);
  TomlFree (Root);
  return TRUE;
''', r'''  UniXNULog ("config: loaded %s", (CONST CHAR16 *)PcdGetPtr (PcdUniXNUConfigPath));
  ApplyRoot (Config, Root);
  gDiagConfig.ApplyState = UniXNUStateOk;
  gDiagConfig.ApplyStatus = 0;
  gDiagConfig.EntryCount = (UINT32)Config->EntryCount;
  gDiagConfig.VolumeState = UniXNUStateOk;
  gDiagConfig.SourceKind  = UniXNUConfigSourceExternal;
  TomlFree (Root);
  return TRUE;
''')
    # instrument UniXNUConfigLoad
    cfg = cfg.replace(r'''  ZeroMem (Config, sizeof (*Config));
  Loaded = FALSE;
''', r'''  ZeroMem (Config, sizeof (*Config));
  Loaded = FALSE;
  UniXNUConfigDiagReset ();
''')
    cfg = cfg.replace(r'''  if (!EFI_ERROR (gBS->HandleProtocol (ImageHandle, &gEfiLoadedImageProtocolGuid, (VOID **)&Self))) {
    Loaded = TryVolume (Config, Self->DeviceHandle);
  }
''', r'''  if (!EFI_ERROR (gBS->HandleProtocol (ImageHandle, &gEfiLoadedImageProtocolGuid, (VOID **)&Self))) {
    gDiagConfig.BootVolumeSeen = 1;
    Loaded = TryVolume (Config, Self->DeviceHandle);
  }
''')
    cfg = cfg.replace(r'''      for (Index = 0; Index < Count && !Loaded && Config->Error[0] == '\0'; Index++) {
        Loaded = TryVolume (Config, Handles[Index]);
      }
''', r'''      for (Index = 0; Index < Count && !Loaded && Config->Error[0] == '\0'; Index++) {
        gDiagConfig.VolumesSeen++;
        Loaded = TryVolume (Config, Handles[Index]);
      }
''')
    cfg = cfg.replace(r'''  if (Loaded) {
    UnicodeSPrint (Label, sizeof (Label), L"config: %s", (CONST CHAR16 *)PcdGetPtr (PcdUniXNUConfigPath));
  } else {
''', r'''  if (Loaded) {
    gDiagConfig.VolumeState = UniXNUStateOk;
    gDiagConfig.SourceKind  = UniXNUConfigSourceExternal;
    UnicodeSPrint (Label, sizeof (Label), L"config: %s", (CONST CHAR16 *)PcdGetPtr (PcdUniXNUConfigPath));
  } else {
    gDiagConfig.VolumeState = UniXNUStateFail;
    gDiagConfig.SourceKind  = UniXNUConfigSourceBuiltin;
''')
    cfg = cfg.replace(r'''    UniXNULog ("config: none found, using built-in configuration");
  }
''', r'''    UniXNULog ("config: none found, using built-in configuration");
  }

  gDiagConfig.EntryCount = (UINT32)Config->EntryCount;
''')
    cfg_path.write_text(cfg)

# ---------------------------------------------------------------- Main.c
main_path = S / 'package/UniXNUPkg/Library/UniXNULib/Main.c'
mn = main_path.read_text()
if 'UniXNUDiagRender' not in mn:
    mn = mn.replace(r'''  Countdown = TRUE;
  for ( ; ;) {
''', r'''  //
  // P0-4: one diagnostic screen before the menu.  It never returns before the
  // countdown ends or a key is pressed, and it cannot boot anything.
  //
  UniXNUDiagRender (&Ui);

  //
  // Diagnostic build: the menu never auto-boots; a timeout only means the
  // manual menu stays up.
  //
  Countdown = FALSE;
  for ( ; ;) {
''')
    main_path.write_text(mn)

print('integration installed')
