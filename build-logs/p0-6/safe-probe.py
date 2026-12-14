#!/usr/bin/env python3
"""P0-6b: make the filesystem probe safe (SFS enumeration only, no AllHandles scan)."""
import pathlib
S = pathlib.Path('/home/sx/chenfeng-local/p04diag')
F = S / 'package/UniXNUPkg/Library/UniXNULib/Config.c'
t = F.read_text()

# 1) replace the whole probe block (from the mRamDiskVendorGuid comment to just before UniXNUConfigLoad)
start = t.find('//\n// P0-6: passive filesystem enumeration.')
end = t.find('VOID\nUniXNUConfigLoad (', start)
if start != -1 and end != -1:
    safe = '''//
// P0-6: passive SimpleFileSystem enumeration.  Reads handles only (the same
// LocateHandleBuffer the config scan already uses); never connects or mounts.
//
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

  Status = gBS->LocateHandleBuffer (ByProtocol, &gEfiSimpleFileSystemProtocolGuid, NULL, &Count, &Handles);
  if (EFI_ERROR (Status) || (Handles == NULL)) {
    return;
  }

  for (Index = 0; Index < Count; Index++) {
    EFI_DEVICE_PATH_PROTOCOL  *Path = NULL;
    UINT8                      NodeType;

    gDiagConfig.SfsTotal++;
    if (EFI_ERROR (gBS->HandleProtocol (Handles[Index], &gEfiDevicePathProtocolGuid, (VOID **)&Path)) ||
        (Path == NULL) || (Path->Length < sizeof (EFI_DEVICE_PATH_PROTOCOL)))
    {
      gDiagConfig.SfsUnknown++;
      continue;
    }
    NodeType = Path->Type;
    if (NodeType == MEDIA_DEVICE_PATH) {
      gDiagConfig.SfsFromFv++;
    } else if ((NodeType == HARDWARE_DEVICE_PATH) || (NodeType == MESSAGING_DEVICE_PATH)) {
      gDiagConfig.SfsFromBlock++;
    } else {
      gDiagConfig.SfsUnknown++;
    }
  }
  FreePool (Handles);
}

'''
    t = t[:start] + safe + t[end:]
    print('probe replaced with the safe version')
else:
    print('probe block not found')

F.write_text(t)

# 2) drop the RAMDISK FS lines from the formatter (the probe no longer sets them)
fmt = S / 'package/UniXNUPkg/Library/UniXNULib/DiagFormat.c'
d = fmt.read_text()
old = '''  L.Line = Lines[Count++];
  LineReset (&L);
  PutLabel (&L, "RAMDISK FS");
  PutText (&L, "h=");
  PutDec (&L, Trace->RamHandleFound);
  PutText (&L, " sfs=");
  PutDec (&L, Trace->RamSfs);

'''
if old in d:
    d = d.replace(old, '')
    fmt.write_text(d)
    print('RAMDISK FS line removed')
else:
    print('RAMDISK FS block not found')

# 3) forward declaration still valid? check
print('probe decl:', 'UniXNUConfigDiagProbeFs (' in F.read_text())
