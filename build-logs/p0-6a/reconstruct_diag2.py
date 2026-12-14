#!/usr/bin/env python3
"""P0-6A: reconstruct the diag2 source baseline in the new staging copy.

diag2 = P0-4 code + text fallback, WITHOUT the P0-6 filesystem additions:
  - header: no six FS fields (v1 layout, sizeof 376)
  - DiagFormat.c: no FS DETAIL line
  - DiagRender.c: no six merge assignments
"""
import pathlib

S = pathlib.Path('/home/sx/chenfeng-local/p06a.work')
P = S / 'package/UniXNUPkg'

# 1) header: drop the six FS fields
h = P / 'Include/Protocol/UniXNUDiag.h'
t = h.read_text()
fs_block = '''  // ---- filesystem detail (P0-6) ----
  UINT32  RamHandleFound;   ///< our vendor DevicePath handle exists
  UINT32  RamSfs;           ///< SimpleFileSystem sits on that handle
  UINT32  SfsTotal;         ///< SimpleFileSystem volumes enumerated
  UINT32  SfsFromFv;        ///< ... whose first device-path node is media/FV
  UINT32  SfsFromBlock;     ///< ... whose first node is a hardware/messaging device
  UINT32  SfsUnknown;       ///< ... anything else

'''
if fs_block in t:
    h.write_text(t.replace(fs_block, ''))
    print('header: six FS fields removed (v1 layout)')
else:
    print('header: FS block not found (already v1?)')

# 2) formatter: drop the FS DETAIL lines
f = P / 'Library/UniXNULib/DiagFormat.c'
t = f.read_text()
start = t.find('  // ---- filesystem detail (P0-6) ----')
end = t.find('  // ---- config ----', start)
if start != -1 and end != -1:
    f.write_text(t[:start] + t[end:])
    print('formatter: FS DETAIL lines removed')
else:
    print('formatter: FS DETAIL block not found')

# 3) render: drop the six merges
r = P / 'Library/UniXNULib/DiagRender.c'
t = r.read_text()
merges = '''    Trace.RamHandleFound  = ConfigTrace->RamHandleFound;
    Trace.RamSfs          = ConfigTrace->RamSfs;
    Trace.SfsTotal        = ConfigTrace->SfsTotal;
    Trace.SfsFromFv       = ConfigTrace->SfsFromFv;
    Trace.SfsFromBlock    = ConfigTrace->SfsFromBlock;
    Trace.SfsUnknown      = ConfigTrace->SfsUnknown;
'''
if merges in t:
    r.write_text(t.replace(merges, ''))
    print('render: six merges removed')
else:
    print('render: merge block not found')

# 4) sanity: the probe must not be present, the build ID still 20261214, page code intact
cfg = (P / 'Library/UniXNULib/Config.c').read_text()
dri = (P / 'Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c').read_text()
ui = (P / 'Library/UniXNULib/Ui.c').read_text()
fr = (P / 'Library/UniXNULib/DiagFormat.c').read_text()
print('probe refs in Config.c:', cfg.count('UniXNUConfigDiagProbeFs'))
print('BuildId 20261214 in driver:', '20261214' in dri)
print('text fallback in Ui.c:', 'CONTINUE IN' in ui)
print('FS DETAIL in formatter:', 'FS DETAIL' in fr)
print('RamHandleFound in header:', 'RamHandleFound' in h.read_text())
print('RECONSTRUCT_DONE')
