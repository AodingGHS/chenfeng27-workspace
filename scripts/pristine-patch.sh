#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/pristine-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-pristine"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-pristine' in t:
    print('already patched')
    raise SystemExit(0)
anchor = '''  PE_parse_boot_argn ("native-ufs-nostop", &gNoStop, sizeof (gNoStop));'''
assert anchor in t, 'anchor'
block = '''  {
    unsigned pristine = 0;
    PE_parse_boot_argn ("native-ufs-pristine", &pristine, sizeof (pristine));
    if (pristine) {
      // Snapshot of what the bootloader handed over, taken before any write of our own.  This is the
      // state in which its own commands worked; comparing it with the state we program tells us which
      // step of ours destroys the transfer path.
      panic ("NATIVE_UFS pristine\\n"
             "cap=%08x ver=%08x hcs=%08x hce=%08x is=%08x ie=%08x\\n"
             "utrlba=%08x %08x utrldb=%08x utrlsr=%08x utrlclr=%08x\\n"
             "utmrlba=%08x %08x utmrldb=%08x utmrlrsr=%08x\\n"
             "uecpa=%08x uecdl=%08x uecn=%08x uect=%08x uecdme=%08x\\n"
             "utriacr=%08x",
             read32 (gHost.hc, 0x00), read32 (gHost.hc, 0x08),
             read32 (gHost.hc, 0x30), read32 (gHost.hc, 0x34),
             read32 (gHost.hc, 0x20), read32 (gHost.hc, 0x24),
             read32 (gHost.hc, 0x50), read32 (gHost.hc, 0x54),
             read32 (gHost.hc, 0x58), read32 (gHost.hc, 0x60), read32 (gHost.hc, 0x5c),
             read32 (gHost.hc, 0x70), read32 (gHost.hc, 0x74),
             read32 (gHost.hc, 0x78), read32 (gHost.hc, 0x80),
             read32 (gHost.hc, 0x38), read32 (gHost.hc, 0x3c),
             read32 (gHost.hc, 0x40), read32 (gHost.hc, 0x44),
             read32 (gHost.hc, 0x48), read32 (gHost.hc, 0x4c));
    }
  }
'''
t = t.replace(anchor, block + anchor, 1)
p.write_text(t)
print('native-ufs-pristine=1 added')
PY
grep -n 'native-ufs-pristine' "$F" | head -2
echo "PRISTINE_PATCH_DONE"
