#!/usr/bin/env python3
"""P0-6A: on the verified diag2 baseline, add only:
  1) the build identifier 20261214 -> 60601 (title line unchanged, still 20 lines);
  2) a >=10 s forced first-screen hold that ignores residual key presses.
No struct change, no new lines, no scanning, no new drivers.
"""
import pathlib

S = pathlib.Path('/home/sx/chenfeng-local/p06a.work')
P = S / 'package/UniXNUPkg'

OLD_ID = '20261214'
NEW_ID = '60601'

# ---- 1) build id: driver + render fallback ----
dri = P / 'Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c'
t = dri.read_text()
assert 'mDiag.BuildId      = ' + OLD_ID + ';' in t, 'driver BuildId pattern missing'
t = t.replace('mDiag.BuildId      = ' + OLD_ID + ';', 'mDiag.BuildId      = ' + NEW_ID + ';')
dri.write_text(t)
print('driver BuildId ->', NEW_ID)

ren = P / 'Library/UniXNULib/DiagRender.c'
t = ren.read_text()
assert 'Trace.BuildId      = ' + OLD_ID + ';' in t, 'render BuildId pattern missing'
t = t.replace('Trace.BuildId      = ' + OLD_ID + ';', 'Trace.BuildId      = ' + NEW_ID + ';')
ren.write_text(t)
print('render BuildId ->', NEW_ID)

# ---- 2) page: forced hold + residual key drain ----
ui = P / 'Library/UniXNULib/Ui.c'
t = ui.read_text()

# 2a) add the constant next to the function
marker = 'VOID\nUniXNUUiShowDiagPage ('
assert marker in t
if 'UNIXNU_DIAG_FORCED_MS' not in t:
    t = t.replace(marker,
                  '#define UNIXNU_DIAG_FORCED_MS  10000\n\n'
                  '//\n// Drop every key already queued (fastboot volume keys, stale menu\n'
                  '// input).  The first screen must not be dismissed by them.\n'
                  '//\nSTATIC\nVOID\nDiagDrainKeys (\n  VOID\n  )\n{\n'
                  '  EFI_INPUT_KEY  Key;\n\n'
                  '  if (gST->ConIn == NULL) {\n    return;\n  }\n'
                  '  while (!EFI_ERROR (gST->ConIn->ReadKeyStroke (gST->ConIn, &Key))) {\n  }\n'
                  '}\n\n' + marker)

# 2b) text branch: drain, ignore keys during the forced window, re-drain at the boundary
old_text = '''    gST->ConOut->EnableCursor (gST->ConOut, FALSE);
    gST->ConOut->ClearScreen (gST->ConOut);
'''
new_text = '''    gST->ConOut->EnableCursor (gST->ConOut, FALSE);
    gST->ConOut->ClearScreen (gST->ConOut);
    DiagDrainKeys ();
'''
assert old_text in t
t = t.replace(old_text, new_text, 1)

old_key_text = '''      if ((gST->ConIn != NULL) && !EFI_ERROR (gST->ConIn->ReadKeyStroke (gST->ConIn, &Key))) {
        break;
      }
      gBS->Stall (250000);
      ElapsedMs += 250;
    }
    gST->ConOut->OutputString (gST->ConOut, L"\\r\\n");
    return;'''
new_key_text = '''      if (ElapsedMs >= UNIXNU_DIAG_FORCED_MS) {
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
    gST->ConOut->OutputString (gST->ConOut, L"\\r\\n");
    return;'''
assert old_key_text in t
t = t.replace(old_key_text, new_key_text, 1)

# 2c) graphics branch: same rule
old_key_gfx = '''    if ((gST->ConIn != NULL) && !EFI_ERROR (gST->ConIn->ReadKeyStroke (gST->ConIn, &Key))) {
      break;
    }
    gBS->Stall (250000);
    ElapsedMs += 250;
  }
}'''
new_key_gfx = '''    if (ElapsedMs >= UNIXNU_DIAG_FORCED_MS) {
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
}'''
assert old_key_gfx in t
t = t.replace(old_key_gfx, new_key_gfx, 1)

# 2d) graphics branch: drain before the first paint
old_gfx = '''  FillRect (Ui, 0, 0, Ui->Width, Ui->Height, Black);
'''
new_gfx = '''  DiagDrainKeys ();
  FillRect (Ui, 0, 0, Ui->Width, Ui->Height, Black);
'''
assert old_gfx in t
t = t.replace(old_gfx, new_gfx, 1)
ui.write_text(t)
print('page: forced 10 s hold + key drain installed')

# ---- sanity ----
print()
print('--- sanity ---')
print('BuildId 60601 in driver:', 'mDiag.BuildId      = 60601;' in dri.read_text())
print('20261214 left anywhere in package:', end=' ')
import subprocess
r = subprocess.run(['grep', '-rl', '20261214', str(P)], capture_output=True, text=True)
print(r.stdout.strip() or '(none)')
print('FORCED_MS defined:', 'UNIXNU_DIAG_FORCED_MS' in ui.read_text())
print('DiagDrainKeys calls:', ui.read_text().count('DiagDrainKeys ()'))
