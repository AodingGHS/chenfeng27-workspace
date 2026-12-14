#!/usr/bin/env python3
"""Fix the probe placement: remove the stray call inside TryVolume, add a forward declaration."""
import pathlib
S = pathlib.Path('/home/sx/chenfeng-local/p04diag')
F = S / 'package/UniXNUPkg/Library/UniXNULib/Config.c'
t = F.read_text()

# 1) remove the stray call inside TryVolume (the one right after ApplyStatus = 0)
bad = '''  gDiagConfig.ApplyState = UniXNUStateOk;
  gDiagConfig.ApplyStatus = 0;
  UniXNUConfigDiagProbeFs ();
  gDiagConfig.EntryCount = (UINT32)Config->EntryCount;'''
good = '''  gDiagConfig.ApplyState = UniXNUStateOk;
  gDiagConfig.ApplyStatus = 0;
  gDiagConfig.EntryCount = (UINT32)Config->EntryCount;'''
if bad in t:
    t = t.replace(bad, good)
    print('stray call inside TryVolume removed')
else:
    print('stray call pattern not found')

# 2) forward declaration before TryVolume
anchor = '''STATIC
BOOLEAN
TryVolume ('''
if 'UniXNUConfigDiagProbeFs (VOID);' not in t:
    t = t.replace(anchor, 'VOID\nUniXNUConfigDiagProbeFs (\n  VOID\n  );\n\n' + anchor, 1)
    print('forward declaration added')

F.write_text(t)
# sanity: how many calls remain (expect: 1 declaration + 1 call + 1 definition)
import re
print('occurrences:', len(re.findall(r'UniXNUConfigDiagProbeFs', t)))
