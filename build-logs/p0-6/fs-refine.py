#!/usr/bin/env python3
"""P0-6a: refine the filesystem diagnostics (app side, passive enumeration).

Adds to the diag trace:
  - how many SimpleFileSystem volumes exist and their first device-path node type
    (so FV-backed vs block-device-backed can be told apart);
  - whether our ramdisk's vendor DevicePath handle exists and whether an
    SimpleFileSystem sits on it (i.e. the Fat driver attached).

Nothing here changes the boot flow: it only reads handles/protocols.
"""
import pathlib

S = pathlib.Path('/home/sx/chenfeng-local/p04diag')
O = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/p0-6')

# ---------------------------------------------------------------- header fields
h = S / 'package/UniXNUPkg/Include/Protocol/UniXNUDiag.h'
t = h.read_text()
if 'RamHandleFound' not in t:
    t = t.replace('''  // ---- first error summary ----''',
'''  // ---- filesystem detail (P0-6) ----
  UINT32  RamHandleFound;   ///< our vendor DevicePath handle exists
  UINT32  RamSfs;           ///< SimpleFileSystem sits on that handle
  UINT32  SfsTotal;         ///< SimpleFileSystem volumes enumerated
  UINT32  SfsFromFv;        ///< ... whose first device-path node is media/FV
  UINT32  SfsFromBlock;     ///< ... whose first node is a hardware/messaging device
  UINT32  SfsUnknown;       ///< ... anything else

  // ---- first error summary ----''')
    h.write_text(t)
    print('header fields added')

# ---------------------------------------------------------------- formatter lines
d = S / 'package/UniXNUPkg/Library/UniXNULib/DiagFormat.c'
t = d.read_text()
if 'FS DETAIL' not in t:
    t = t.replace('''  // ---- config ----
  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "CONFIG OPEN");''',
'''  // ---- filesystem detail (P0-6) ----
  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "FS DETAIL");
  PutText (&L, "sfs=");
  PutDec (&L, Trace->SfsTotal);
  PutText (&L, " fv=");
  PutDec (&L, Trace->SfsFromFv);
  PutText (&L, " blk=");
  PutDec (&L, Trace->SfsFromBlock);
  PutText (&L, " oth=");
  PutDec (&L, Trace->SfsUnknown);

  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "RAMDISK FS");
  PutText (&L, "h=");
  PutDec (&L, Trace->RamHandleFound);
  PutText (&L, " sfs=");
  PutDec (&L, Trace->RamSfs);

  // ---- config ----
  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "CONFIG OPEN");''')
    d.write_text(t)
    print('formatter lines added')

# ---------------------------------------------------------------- probe (Config.c)
c = S / 'package/UniXNUPkg/Library/UniXNULib/Config.c'
t = c.read_text()
if 'UniXNUConfigDiagProbeFs' not in t:
    probe = r'''
//
// P0-6: passive filesystem enumeration.  Reads handles/protocols only; never
// connects, mounts or changes the boot flow.
//
STATIC CONST EFI_GUID  mRamDiskVendorGuid = {
  0xA9C6827C, 0x1BD8, 0x410C, { 0x88, 0x5A, 0xC4, 0x65, 0x00, 0xF7, 0xD8, 0x36 }
};

STATIC
BOOLEAN
IsRamDiskPath (
  IN CONST EFI_DEVICE_PATH_PROTOCOL  *Path
  )
{
  CONST VENDOR_DEVICE_PATH  *Vendor;

  if ((Path == NULL) || (Path->Type != HARDWARE_DEVICE_PATH) || (Path->SubType != HW_VENDOR_DP)) {
    return FALSE;
  }

  Vendor = (CONST VENDOR_DEVICE_PATH *)Path;
  return CompareMem (&Vendor->Guid, &mRamDiskVendorGuid, sizeof (EFI_GUID)) == 0;
}

VOID
UniXNUConfigDiagProbeFs (
  VOID
  )
{
  EFI_STATUS                 Status;
  EFI_HANDLE                 *Handles;
  UINTN                      Count;
  UINTN                      Index;

  gDiagConfig.RamHandleFound = 0;
  gDiagConfig.RamSfs         = 0;
  gDiagConfig.SfsTotal       = 0;
  gDiagConfig.SfsFromFv      = 0;
  gDiagConfig.SfsFromBlock   = 0;
  gDiagConfig.SfsUnknown     = 0;

  //
  // Which volumes exist, and are they FV-backed or block-device-backed?
  //
  Status = gBS->LocateHandleBuffer (ByProtocol, &gEfiSimpleFileSystemProtocolGuid, NULL, &Count, &Handles);
  if (!EFI_ERROR (Status)) {
    gDiagConfig.SfsTotal = (UINT32)Count;
    for (Index = 0; Index < Count; Index++) {
      EFI_DEVICE_PATH_PROTOCOL  *Path = NULL;

      if (EFI_ERROR (gBS->HandleProtocol (Handles[Index], &gEfiDevicePathProtocolGuid, (VOID **)&Path)) ||
          (Path == NULL))
      {
        gDiagConfig.SfsUnknown++;
        continue;
      }
      switch (Path->Type) {
        case MEDIA_DEVICE_PATH:
          gDiagConfig.SfsFromFv++;
          break;
        case HARDWARE_DEVICE_PATH:
        case MESSAGING_DEVICE_PATH:
          gDiagConfig.SfsFromBlock++;
          break;
        default:
          gDiagConfig.SfsUnknown++;
          break;
      }
    }
    FreePool (Handles);
  }

  //
  // Does our ramdisk's BlockIo handle still exist, and did the Fat driver put
  // a SimpleFileSystem on it?
  //
  Status = gBS->LocateHandleBuffer (AllHandles, NULL, NULL, &Count, &Handles);
  if (!EFI_ERROR (Status)) {
    for (Index = 0; Index < Count; Index++) {
      EFI_DEVICE_PATH_PROTOCOL  *Path = NULL;

      if (EFI_ERROR (gBS->HandleProtocol (Handles[Index], &gEfiDevicePathProtocolGuid, (VOID **)&Path)) ||
          !IsRamDiskPath (Path))
      {
        continue;
      }
      gDiagConfig.RamHandleFound = 1;
      {
        VOID  *Sfs = NULL;

        if (!EFI_ERROR (gBS->HandleProtocol (Handles[Index], &gEfiSimpleFileSystemProtocolGuid, &Sfs))) {
          gDiagConfig.RamSfs = 1;
        }
      }
    }
    FreePool (Handles);
  }
}

'''
    t = t.replace('''VOID
UniXNUConfigLoad (''', probe + '''VOID
UniXNUConfigLoad (''')
    # merge the new fields in DiagRender: the render copies field by field; add a full struct copy instead
    c.write_text(t)
    print('probe added')

# call the probe at the end of UniXNUConfigLoad (after the entries are final)
t = c.read_text()
if 'UniXNUConfigDiagProbeFs ();' not in t:
    t = t.replace('''  gDiagConfig.EntryCount = (UINT32)Config->EntryCount;
''', '''  UniXNUConfigDiagProbeFs ();
  gDiagConfig.EntryCount = (UINT32)Config->EntryCount;
''')
    c.write_text(t)
    print('probe call added')

# ---------------------------------------------------------------- render: merge the new fields
r = S / 'package/UniXNUPkg/Library/UniXNULib/DiagRender.c'
t = r.read_text()
if 'Trace.SfsTotal' not in t:
    t = t.replace('''    Trace.SourceKind      = ConfigTrace->SourceKind;''',
'''    Trace.SourceKind      = ConfigTrace->SourceKind;
    Trace.RamHandleFound  = ConfigTrace->RamHandleFound;
    Trace.RamSfs          = ConfigTrace->RamSfs;
    Trace.SfsTotal        = ConfigTrace->SfsTotal;
    Trace.SfsFromFv       = ConfigTrace->SfsFromFv;
    Trace.SfsFromBlock    = ConfigTrace->SfsFromBlock;
    Trace.SfsUnknown      = ConfigTrace->SfsUnknown;''')
    r.write_text(t)
    print('render merge added')

print('P0-6a integration done')
