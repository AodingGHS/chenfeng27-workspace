#!/usr/bin/env python3
"""P0-6A: fix the page countdown rounding so the first screen really holds >= 10 s.

  - Remaining rounds UP, so the footer shows 1 until the true end.
  - the loop only breaks when ElapsedMs >= Seconds*1000 AND >= the forced window,
    so a small Seconds can never undercut the 10 s hold.
"""
import pathlib

ui = pathlib.Path('/home/sx/chenfeng-local/p06a.work/package/UniXNUPkg/Library/UniXNULib/Ui.c')
t = ui.read_text()

old_rem = 'Remaining = (Seconds * 1000 > ElapsedMs) ? (UINT32)((Seconds * 1000 - ElapsedMs) / 1000) : 0;'
new_rem = 'Remaining = (Seconds * 1000 > ElapsedMs) ? (UINT32)((Seconds * 1000 - ElapsedMs + 999) / 1000) : 0;'
assert t.count(old_rem) == 2, f'expected 2 Remaining lines, got {t.count(old_rem)}'
t = t.replace(old_rem, new_rem)

old_break_text = '''      if (Remaining == 0) {
        break;
      }
      if (ElapsedMs >= UNIXNU_DIAG_FORCED_MS) {'''
new_break_text = '''      if ((ElapsedMs >= (UINT32)Seconds * 1000) && (ElapsedMs >= UNIXNU_DIAG_FORCED_MS)) {
        break;
      }
      if (ElapsedMs >= UNIXNU_DIAG_FORCED_MS) {'''
assert old_break_text in t
t = t.replace(old_break_text, new_break_text, 1)

old_break_gfx = '''    if (Remaining == 0) {
      break;
    }
    if (ElapsedMs >= UNIXNU_DIAG_FORCED_MS) {'''
new_break_gfx = '''    if ((ElapsedMs >= (UINT32)Seconds * 1000) && (ElapsedMs >= UNIXNU_DIAG_FORCED_MS)) {
      break;
    }
    if (ElapsedMs >= UNIXNU_DIAG_FORCED_MS) {'''
assert old_break_gfx in t
t = t.replace(old_break_gfx, new_break_gfx, 1)

ui.write_text(t)
print('page countdown fixed (ceil + 10 s floor)')
print('breaks:', t.count('(UINT32)Seconds * 1000'))
