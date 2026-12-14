#!/usr/bin/env python3
"""P0-6c: bisect - remove the probe entirely, keep only the FS DETAIL display line (values 0)."""
import pathlib
S = pathlib.Path('/home/sx/chenfeng-local/p04diag')
F = S / 'package/UniXNUPkg/Library/UniXNULib/Config.c'
t = F.read_text()

# 1) remove the probe definition block
start = t.find('//\n// P0-6: passive SimpleFileSystem enumeration.')
end = t.find('VOID\nUniXNUConfigLoad (', start)
if start != -1 and end != -1:
    t = t[:start] + t[end:]
    print('probe definition removed')
# 2) remove the forward declaration
t = t.replace('''VOID
UniXNUConfigDiagProbeFs (
  VOID
  );

''', '')
# 3) remove the call
t = t.replace('''  UniXNUConfigDiagProbeFs ();
''', '')
F.write_text(t)
print('probe call/decl removed; remaining refs:', t.count('UniXNUConfigDiagProbeFs'))
