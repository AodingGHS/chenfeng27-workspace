#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/doorbell-probe-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-doorbell"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-doorbell' in t:
    print('already patched')
    raise SystemExit(0)
old = '''      const uint32_t gen0 = hostCompletionCount (0);
      hostWrite (0x58, 1);                       // ring slot 0: last MMIO touch'''
new = '''      const uint32_t gen0 = hostCompletionCount (0);
      unsigned doorbell = 0;
      PE_parse_boot_argn ("native-ufs-doorbell", &doorbell, sizeof (doorbell));
      if (doorbell) {
        // No MMIO read after the doorbell: if this panic shows up the write itself returned, if the
        // screen stays on the colour bars the write is what stalls the bus.
        hostWrite (0x58, 1);
        __asm__ volatile ("dsb sy" ::: "memory");
        panic ("NATIVE_UFS doorbell: write returned");
      }
      hostWrite (0x58, 1);                       // ring slot 0: last MMIO touch'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('native-ufs-doorbell=1 added (no MMIO read after the write)')
PY
grep -n 'native-ufs-doorbell' "$F" | head -2
echo "DOORBELL_PROBE_DONE"
