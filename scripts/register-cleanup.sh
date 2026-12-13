#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/register-cleanup.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-regclean"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
applied = []

# 1) adoptAndRead: the same UTMRLBA/UTRLRSR confusion as RootQueue.h had.
pairs = [
    ('  write32 (hc, 0x60, 0);            // stop the firmware\'s request list',
     '  write32 (hc, 0x5c, 0);            // UTRLRSR = 0: stop the firmware\'s request list'),
    ('  while ((read32 (hc, 0x60) & 1) && stopLoops--) IODelay (10);',
     '  while ((read32 (hc, 0x5c) & 1) && stopLoops--) IODelay (10);'),
    ('  if (read32 (hc, 0x60) & 1) panic ("NATIVE_UFS adopt: request list did not stop");',
     '  if (read32 (hc, 0x5c) & 1) panic ("NATIVE_UFS adopt: request list did not stop");'),
    ('  write32 (hc, 0x60, 1);',
     '  write32 (hc, 0x5c, 1);            // UTRLRSR = 1: publish the new list'),
    ('  if (doorbellBefore != 0 || read32 (hc, 0x78) != 0) {',
     '  if (doorbellBefore != 0 || read32 (hc, 0x68) != 0) {'),
]
for old, new in pairs:
    if old in t:
        t = t.replace(old, new, 1); applied.append(old.strip()[:40])

# 2) the register dump probe: use real UFSHCI offsets instead of 0x14/0x18/0x1c/0x70/0x80/0x88.
old = '''             "utrle=%08x utrlrsr=%08x ucrdy=%08x\\n"
             "uecpa=%08x %08x utmrlba=%08x %08x utmrldb=%08x utmrlrsr=%08x\\n"
             "uiccmd=%08x uicargs1=%08x uicargs2=%08x uicargs3=%08x",'''
new = '''             "uecpa=%08x uecdl=%08x uecn=%08x uect=%08x uecdme=%08x\\n"
             "utmrlba=%08x %08x utmrldb=%08x utmrlrsr=%08x\\n"
             "uiccmd=%08x uicargs1=%08x uicargs2=%08x uicargs3=%08x",'''
if old in t:
    t = t.replace(old, new, 1); applied.append('regdump labels')

old = '''             read32 (gHost.hc, 0x14), read32 (gHost.hc, 0x18),
             read32 (gHost.hc, 0x1c),
             read32 (gHost.hc, 0x70), read32 (gHost.hc, 0x74),
             read32 (gHost.hc, 0x80), read32 (gHost.hc, 0x84),
             read32 (gHost.hc, 0x88), read32 (gHost.hc, 0x8c),'''
new = '''             read32 (gHost.hc, 0x38), read32 (gHost.hc, 0x3c),
             read32 (gHost.hc, 0x40), read32 (gHost.hc, 0x44),
             read32 (gHost.hc, 0x48),
             read32 (gHost.hc, 0x60), read32 (gHost.hc, 0x64),
             read32 (gHost.hc, 0x68), read32 (gHost.hc, 0x6c),'''
if old in t:
    t = t.replace(old, new, 1); applied.append('regdump offsets')
p.write_text(t)
print('applied:', len(applied))
for a in applied: print(' -', a)
PY
grep -n '0x5c' "$F" | head -6
echo "REGISTER_CLEANUP_DONE"
