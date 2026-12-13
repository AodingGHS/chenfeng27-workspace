#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/hibexit-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-hibexit"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-hibexit' in t:
    print('already patched')
    raise SystemExit(0)

# 1) pristine snapshot: include the auto-hibernate timer and the identity registers.
old = '''             "utriacr=%08x",'''
new = '''             "utriacr=%08x ahit=%08x pid=%08x mid=%08x\\n"
             "nutrs=%u nutmrs=%u autohs=%u as64=%u",'''
assert old in t, 'pristine labels'
t = t.replace(old, new, 1)
old = '''             read32 (gHost.hc, 0x48), read32 (gHost.hc, 0x4c));'''
new = '''             read32 (gHost.hc, 0x48), read32 (gHost.hc, 0x4c),
             read32 (gHost.hc, 0x18), read32 (gHost.hc, 0x10), read32 (gHost.hc, 0x14),
             (read32 (gHost.hc, 0x00) & 0x0fU) + 1U,
             ((read32 (gHost.hc, 0x00) >> 16) & 0x07U) + 1U,
             (read32 (gHost.hc, 0x00) >> 23) & 1U,
             (read32 (gHost.hc, 0x00) >> 24) & 1U);'''
assert old in t, 'pristine args'
t = t.replace(old, new, 1)

# 2) hibernate exit probe, right before the link-startup probe so it can run first.
old = '''  {
    unsigned linkstart = 0;
    PE_parse_boot_argn ("native-ufs-linkstart", &linkstart, sizeof (linkstart));'''
new = '''  {
    unsigned hibexit = 0;
    PE_parse_boot_argn ("native-ufs-hibexit", &hibexit, sizeof (hibexit));
    if (hibexit) {
      // CAP.AutoHs is set on this controller, so the bootloader may have armed the auto-hibernate
      // idle timer; a hibernated link answers no UTP request and the doorbell write then stalls.
      const uint32_t ahit = read32 (gHost.hc, 0x18);
      hostWrite (0x18, 0);                     // disable auto-hibernate
      IODelay (100);
      uint32_t value = 0;
      const uint32_t code = hostDme (0x18, 0, 0, 0, &value);   // UIC DME_HIBERNATE_EXIT
      uint32_t is = 0;
      unsigned loops = 0;
      for (; loops < 1000; loops++) {
        is = read32 (gHost.hc, 0x20);
        if (is & (1U << 5)) break;           // UHXS: hibernate exit status
        IODelay (100);
      }
      const uint32_t hcs = read32 (gHost.hc, 0x30);
      if (hibexit == 2) {
        panic ("NATIVE_UFS hibexit: ahitBefore=%08x code=%x is=%08x uhxs=%u loops=%u\\n"
               "hcs=%08x dp=%u ulss=%u",
               ahit, code, is, (is >> 5) & 1U, loops, hcs, hcs & 1U, (is >> 8) & 1U);
      }
      gRootDiagnostic.stage = "hibernate exit";
    }
  }
  {
    unsigned linkstart = 0;
    PE_parse_boot_argn ("native-ufs-linkstart", &linkstart, sizeof (linkstart));'''
assert old in t, 'hibexit anchor'
t = t.replace(old, new, 1)
p.write_text(t)
print('native-ufs-hibexit=1|2 added, pristine dump extended (ahit/pid/mid/nutrs/nutmrs/autohs/as64)')
PY
grep -n 'native-ufs-hibexit\|hibexit == 2' "$F" | head -3
echo "HIBEXIT_PATCH_DONE"
