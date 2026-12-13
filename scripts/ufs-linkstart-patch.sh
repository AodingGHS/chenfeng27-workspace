#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-linkstart-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-linkstart"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-linkstart' in t:
    print('already patched')
    raise SystemExit(0)
old = '''  {
    unsigned tm = 0;
    PE_parse_boot_argn ("native-ufs-tm", &tm, sizeof (tm));'''
new = '''  {
    unsigned linkstart = 0;
    PE_parse_boot_argn ("native-ufs-linkstart", &linkstart, sizeof (linkstart));
    if (linkstart) {
      // EDK2's UfsDeviceDetection issues UIC DME_LINKSTARTUP (opcode 0x16) and then waits for
      // IS.ULSS (bit 8) before publishing the lists.  This driver used opcode 0x07, which the
      // controller answers with an error code, so the link was never trained here.
      uint32_t value = 0;
      const uint32_t code = hostDme (0x16, 0, 0, 0, &value);
      uint32_t is = 0;
      unsigned loops = 0;
      for (; loops < 1000; loops++) {
        is = read32 (gHost.hc, 0x20);
        if (is & (1U << 8)) break;          // ULSS: link startup status
        IODelay (100);
      }
      const uint32_t hcs = read32 (gHost.hc, 0x30);
      panic ("NATIVE_UFS linkstart: code=%x is=%08x ulss=%u loops=%u\\n"
             "hcs=%08x dp=%u uecpa=%08x uecdl=%08x uecn=%08x uect=%08x",
             code, is, (is >> 8) & 1U, loops, hcs, hcs & 1U,
             read32 (gHost.hc, 0x38), read32 (gHost.hc, 0x3c),
             read32 (gHost.hc, 0x40), read32 (gHost.hc, 0x44));
    }
  }
  {
    unsigned tm = 0;
    PE_parse_boot_argn ("native-ufs-tm", &tm, sizeof (tm));'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('native-ufs-linkstart=1 added (DME_LINKSTARTUP opcode 0x16 + ULSS wait)')
PY
grep -n 'native-ufs-linkstart\|0x16, 0, 0, 0' "$F" | head -3
echo "UFS_LINKSTART_PATCH_DONE"
