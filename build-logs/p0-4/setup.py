#!/usr/bin/env python3
"""P0-4: install the driver, the DEC/INF entries, and verify the integration markers."""
import pathlib
import re

S = pathlib.Path('/home/sx/chenfeng-local/p04diag')
O = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/p0-4')

# ---- driver ----
draft = O / 'UniXNURamDiskDxe.c'
dst = S / 'package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c'
dst.write_text(draft.read_text())

# ---- DEC: declare the protocol GUID ----
dec = S / 'package/UniXNUPkg/UniXNUPkg.dec'
d = dec.read_text()
if 'gUniXNUDiagProtocolGuid' not in d:
    d = d.replace(
        '  ## Optional protocol for tools listed in UniXNU\'s Tools menu.',
        '  ## P0-4 read-only diagnostic trace published by UniXNURamDiskDxe\n'
        '  #  (Include/Protocol/UniXNUDiag.h).\n'
        '  gUniXNUDiagProtocolGuid    = { 0x7a1c5e34, 0x9b2d, 0x4f6a, { 0x8e, 0x15, 0xc4, 0x73, 0x2a, 0x9f, 0x61, 0x05 } }\n\n'
        '  ## Optional protocol for tools listed in UniXNU\'s Tools menu.')
    dec.write_text(d)

# ---- lib INF: sources + protocol ----
lib = S / 'package/UniXNUPkg/Library/UniXNULib/UniXNULib.inf'
t = lib.read_text()
if 'DiagFormat.c' not in t:
    t = t.replace('  Config.c\n', '  Config.c\n  DiagFormat.c\n  DiagRender.c\n')
    t = t.replace('  gUniXNULoaderProtocolGuid   ## SOMETIMES_CONSUMES',
                  '  gUniXNULoaderProtocolGuid   ## SOMETIMES_CONSUMES\n'
                  '  gUniXNUDiagProtocolGuid     ## SOMETIMES_CONSUMES')
    lib.write_text(t)

# ---- driver INF: protocol ----
dinf = S / 'package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.inf'
t = dinf.read_text()
if 'gUniXNUDiagProtocolGuid' not in t:
    if '[Protocols]' in t:
        t = t.replace('[Protocols]', '[Protocols]\n  gUniXNUDiagProtocolGuid           ## SOMETIMES_PRODUCES', 1)
    else:
        t = t.rstrip() + '\n\n[Protocols]\n  gUniXNUDiagProtocolGuid           ## SOMETIMES_PRODUCES\n'
    dinf.write_text(t)

# ---- verify markers ----
def count(p, needle):
    return p.read_text().count(needle)

checks = {
    'Ui.c diag page': count(S/'package/UniXNUPkg/Library/UniXNULib/Ui.c', 'UniXNUUiShowDiagPage'),
    'Config.c diag': count(S/'package/UniXNUPkg/Library/UniXNULib/Config.c', 'gDiagConfig'),
    'Main.c render': count(S/'package/UniXNUPkg/Library/UniXNULib/Main.c', 'UniXNUDiagRender'),
    'Internal.h proto': count(S/'package/UniXNUPkg/Library/UniXNULib/Internal.h', 'UniXNUDiagRender'),
    'DiagRender.c exists': (S/'package/UniXNUPkg/Library/UniXNULib/DiagRender.c').is_file(),
    'DiagFormat.c exists': (S/'package/UniXNUPkg/Library/UniXNULib/DiagFormat.c').is_file(),
    'driver countdown': count(S/'package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c', 'gUniXNUDiagProtocolGuid'),
    'DEC guid': count(S/'package/UniXNUPkg/UniXNUPkg.dec', 'gUniXNUDiagProtocolGuid'),
    'lib INF sources': count(S/'package/UniXNUPkg/Library/UniXNULib/UniXNULib.inf', 'DiagFormat.c'),
    'driver INF guid': count(S/'package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.inf', 'gUniXNUDiagProtocolGuid'),
}
for k, v in checks.items():
    print(f'  {k}: {v}')
print('SETUP_DONE')
