#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-nostop.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-nostop"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

old = '''  write32 (hc, 0x24, 0);            // mask interrupts
  write32 (hc, 0x60, 0);            // stop the firmware's request list
  __asm__ volatile ("dsb sy" ::: "memory");
  unsigned stopLoops = 10000;
  while ((read32 (hc, 0x60) & 1) && stopLoops--) IODelay (10);
  if (read32 (hc, 0x60) & 1) panic ("NATIVE_UFS adopt: request list did not stop");
  smmuBypassStream (0x60, smmuMap, smmuReport, phys, 16384);
  write32 (hc, 0x50, static_cast<uint32_t> (phys));
  write32 (hc, 0x54, static_cast<uint32_t> (phys >> 32));
  write32 (hc, 0x20, 0xffffffffU);  // clear stale status
  write32 (hc, 0x60, 1);
  if (!waitSet (hc, 0x30, 0x2, 100000)) {
    panic ("NATIVE_UFS adopt: request list not ready hcs=%08x", read32 (hc, 0x30));
  }'''
new = '''  // native-ufs-nostop: leave the firmware's request list running. Only the UTRD in slot 0 is
  // rewritten and the doorbell rung, so nothing about the controller's list state changes.
  unsigned noStop = 0;
  PE_parse_boot_argn ("native-ufs-nostop", &noStop, sizeof (noStop));
  if (!noStop) {
    write32 (hc, 0x24, 0);            // mask interrupts
    write32 (hc, 0x60, 0);            // stop the firmware's request list
    __asm__ volatile ("dsb sy" ::: "memory");
    unsigned stopLoops = 10000;
    while ((read32 (hc, 0x60) & 1) && stopLoops--) IODelay (10);
    if (read32 (hc, 0x60) & 1) panic ("NATIVE_UFS adopt: request list did not stop");
  }
  smmuBypassStream (0x60, smmuMap, smmuReport, phys, 16384);
  if (!noStop) {
    write32 (hc, 0x50, static_cast<uint32_t> (phys));
    write32 (hc, 0x54, static_cast<uint32_t> (phys >> 32));
    write32 (hc, 0x20, 0xffffffffU);  // clear stale status
    write32 (hc, 0x60, 1);
    if (!waitSet (hc, 0x30, 0x2, 100000)) {
      panic ("NATIVE_UFS adopt: request list not ready hcs=%08x", read32 (hc, 0x30));
    }
  }'''
assert old in t, 'adopt queue block'
p.write_text(t.replace(old, new, 1))
print('native-ufs-nostop=1 added')
PY
grep -n 'native-ufs-nostop' "$F" | head -3
echo "UFS_NOSTOP_DONE"
