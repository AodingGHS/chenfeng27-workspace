#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-fwfmt.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-fwfmt"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

helper = '''// Submit one command using the exact descriptor layout the firmware left behind (dump: UTRD
// dword0=0x01000000, dword6=0x00080010, dword7=0x00180000, UCD at list+0x400) and the firmware's
// own running request list. native-ufs-fwfmt=1.
void NativeUfs::adoptFirmwareFormat (void)
{
  OSSharedPtr<IOMemoryMap> hcMap;
  uintptr_t hc = mapPhys (UFS_HC_BASE, UFS_HC_SIZE, hcMap);
  if (!hc) panic ("NATIVE_UFS fwfmt: controller map failed");
  const uint64_t list = (uint64_t (read32 (hc, 0x54)) << 32) | read32 (hc, 0x50);
  if (!list || (list & 0xfff)) panic ("NATIVE_UFS fwfmt: no list base=%llx", list);
  IOMemoryDescriptor *region = IOMemoryDescriptor::withPhysicalAddress (list, 16384, kIODirectionInOut);
  OSSharedPtr<IOMemoryMap> map;
  if (region) {
    map = OSSharedPtr<IOMemoryMap> (region->map (kIOMapAnywhere), OSNoRetain);
    region->release ();
  }
  if (!map) panic ("NATIVE_UFS fwfmt: list map failed base=%llx", list);
  uint8_t *virt = reinterpret_cast<uint8_t *> (map->getVirtualAddress ());
  uint8_t *utrd = virt;                  // entry 0
  uint8_t *ucd = virt + 0x400;           // the firmware's UCD offset
  const uint64_t ucdPhys = list + 0x400;

  for (unsigned i = 0; i < 32; i++) utrd[i] = 0;
  for (unsigned i = 0; i < 128; i++) ucd[i] = 0;
  // UTRD, byte for byte the layout the dump shows.
  *reinterpret_cast<uint32_t *> (utrd + 0) = 0x01000000U;
  *reinterpret_cast<uint32_t *> (utrd + 8) = 0x0fU;                    // OCS: not completed
  *reinterpret_cast<uint32_t *> (utrd + 16) = static_cast<uint32_t> (ucdPhys);
  *reinterpret_cast<uint32_t *> (utrd + 20) = static_cast<uint32_t> (ucdPhys >> 32);
  *reinterpret_cast<uint32_t *> (utrd + 24) = 0x00080010U;             // response length/offset, as dumped
  *reinterpret_cast<uint32_t *> (utrd + 28) = 0x00180000U;             // PRDT offset, as dumped
  // NOP OUT UPIU.
  ucd[0] = 0x01; ucd[1] = 0x00; ucd[2] = 0x00; ucd[3] = 0x01;
  cacheCivac (virt, 16384);
  __asm__ volatile ("dsb sy" ::: "memory");
  write32 (hc, 0x20, 0xffffffffU);
  write32 (hc, 0x58, 1);
  uint32_t polls = 0;
  for (;;) {
    const uint32_t is = read32 (hc, 0x20);
    const uint32_t db = read32 (hc, 0x58);
    if (!(db & 1) || (is & 1)) break;
    if (++polls > 400000U) break;
    IODelay (1);
  }
  cacheCivac (virt, 16384);
  panic ("NATIVE_UFS fwfmt: nop out\\n"
         "polls=%u is=%08x db=%08x hcs=%08x rsr=%08x\\n"
         "utrd0=%08x ocs=%02x rsp=%02x %02x tag=%02x\\n"
         "ucd=%08x %08x %08x %08x",
         polls, read32 (hc, 0x20), read32 (hc, 0x58), read32 (hc, 0x30), read32 (hc, 0x60),
         *reinterpret_cast<volatile uint32_t *> (utrd), *reinterpret_cast<volatile uint32_t *> (utrd + 8) & 0xff,
         ucd[32 + 6], ucd[32 + 7], ucd[32 + 3],
         getBe32Store (ucd + 32), getBe32Store (ucd + 36), getBe32Store (ucd + 40), getBe32Store (ucd + 44));
}

'''
anchor = 'void NativeUfs::adoptAndRead (unsigned level)\n{'
assert anchor in t
t = t.replace(anchor, helper + anchor, 1)

# dispatch: native-ufs-fwfmt=1 runs it
old = '''  if (probe == 6) {
    dumpFirmwareList ();
  }'''
new = '''  if (probe == 6) {
    dumpFirmwareList ();
  }
  {
    unsigned fwfmt = 0;
    PE_parse_boot_argn ("native-ufs-fwfmt", &fwfmt, sizeof (fwfmt));
    if (fwfmt) {
      adoptFirmwareFormat ();
    }
  }'''
assert old in t
t = t.replace(old, new, 1)

# a tiny big-endian accessor for the dump
old = 'static uint32_t be32w (const uint8_t *at)'
new = '''static uint32_t getBe32Store (const uint8_t *at)
{
  return (uint32_t (at[0]) << 24) | (uint32_t (at[1]) << 16) | (uint32_t (at[2]) << 8) | at[3];
}

static uint32_t be32w (const uint8_t *at)'''
assert old in t
t = t.replace(old, new, 1)
p.write_text(t)
print('adoptFirmwareFormat added (native-ufs-fwfmt=1)')
PY
grep -n 'adoptFirmwareFormat\|native-ufs-fwfmt' "$F" | head -5
echo "UFS_FWFMT_DONE"
