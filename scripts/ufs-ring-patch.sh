#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-ring-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-ring"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-ring' in t:
    print('already patched')
    raise SystemExit(0)
old = '''  gRootDiagnostic.stage = "SMMU and request list";
  if (!hostStopQueue (why)) return false;'''
new = '''  {
    unsigned ring = 0;
    PE_parse_boot_argn ("native-ufs-ring", &ring, sizeof (ring));
    if (ring) {
      // Minimal-intrusion test: keep the firmware's published list and its UTRLBA/UTRLRSR untouched,
      // ring slot 0 as it stands and poll with IODelay only.  If this hangs, the doorbell is unusable
      // in the handed-over state; if it completes, the firmware's own list can carry our commands.
      const uint32_t isBefore = read32 (gHost.hc, 0x20);
      const uint32_t ba = read32 (gHost.hc, 0x50);
      const uint32_t bau = read32 (gHost.hc, 0x54);
      const uint32_t utrlsr = read32 (gHost.hc, 0x60);
      const uint32_t dbBefore = read32 (gHost.hc, 0x58);
      hostWrite (0x20, isBefore);            // clear stale status
      hostWrite (0x58, 1);                   // ring slot 0 of the firmware's list
      unsigned loops = 0;
      uint32_t db = 1, is = 0;
      for (; loops < 2000; loops++) {
        db = read32 (gHost.hc, 0x58) & 1U;
        is = read32 (gHost.hc, 0x20);
        if (!db || is) break;
        IODelay (100);
      }
      panic ("NATIVE_UFS ring: dbBefore=%u db=%u is=%08x loops=%u\\n"
             "ba=%08x %08x utrlsr=%08x hcs=%08x",
             dbBefore, db, is, loops, ba, bau, utrlsr, read32 (gHost.hc, 0x30));
    }
  }
  gRootDiagnostic.stage = "SMMU and request list";
  if (!hostStopQueue (why)) return false;'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('native-ufs-ring=1 added')
PY
grep -n 'native-ufs-ring' "$F" | head -2
echo "UFS_RING_PATCH_DONE"
