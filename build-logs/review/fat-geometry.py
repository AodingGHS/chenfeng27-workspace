#!/usr/bin/env python3
"""Offline FAT geometry check of the ramdisk payload used on the device.

EDK2 EnhancedFatDxe rejects (EFI_VOLUME_CORRUPTED, silently, no SFS):
  - FAT12/FAT16: MaxCluster >= 0xFFF5 (65525)
  - FAT32:       MaxCluster <  0xFFF5 (65525)
This checks our actual payloads.
"""
import struct
from pathlib import Path

W = Path('/mnt/e/新建文件夹 (2)')

CANDIDATES = [
    'out/firstboot/ramdisk2.img',            # the 94 MB packed ramdisk (B/C rounds)
    'out/firstboot/ramdisk-f16-16m.img',     # the old 16 MiB baseline if present
]


def check(p: Path):
    if not p.is_file():
        print(f'--- {p.name}: MISSING')
        return
    d = p.read_bytes()[:65536]
    print(f'--- {p.name} ({p.stat().st_size:,} bytes)')
    bs = d[11:12][0] if False else struct.unpack_from('<H', d, 11)[0]
    spc = d[13]
    rsv = struct.unpack_from('<H', d, 14)[0]
    nfats = d[16]
    rootent = struct.unpack_from('<H', d, 17)[0]
    tot16 = struct.unpack_from('<H', d, 19)[0]
    media = d[21]
    spf16 = struct.unpack_from('<H', d, 22)[0]
    tot32 = struct.unpack_from('<I', d, 32)[0]
    spf32 = struct.unpack_from('<I', d, 36)[0]
    extflags = struct.unpack_from('<H', d, 40)[0]
    fsver = struct.unpack_from('<H', d, 42)[0]
    rootclus = struct.unpack_from('<I', d, 44)[0]
    sig = struct.unpack_from('<H', d, 510)[0]
    oem = d[3:11].decode('latin1', errors='replace')
    print(f'  OEM={oem!r} SectorSize={bs} SPC={spc} Reserved={rsv} NumFats={nfats}')
    print(f'  RootEntries={rootent} Tot16={tot16} Media=0x{media:02x} SPF16={spf16}')
    print(f'  Tot32={tot32} SPF32={spf32} ExtFlags=0x{extflags:04x} FsVer={fsver} RootCluster={rootclus}')
    print(f'  boot sig=0x{sig:04x} (need 0xaa55)')
    total = tot32 if tot32 else tot16
    spf = spf32 if spf32 else spf16
    if bs != 512 or spc == 0 or total == 0 or spf == 0:
        print('  ! invalid BPB fields')
        return
    rootdir = ((rootent * 32) + bs - 1) // bs
    datasec = total - (rsv + nfats * spf + rootdir)
    clusters = datasec // spc
    print(f'  -> TotalSectors={total} RootDirSectors={rootdir} DataSectors={datasec} **MaxCluster={clusters}**')
    fat_type = 'FAT12' if clusters < 4085 else ('FAT16' if clusters < 65525 else 'FAT32')
    ok = True
    if clusters < 4085:
        ok = False; reason = 'EDK2 rejects FAT12 (only 12/16 via FAT16 thresholds)'
    elif clusters < 65525:
        # FAT16: valid if < 0xFFF5
        ok = clusters < 0xFFF5
        reason = f'FAT16: MaxCluster {clusters} < 65525 -> EDK2 OK' if ok else 'FAT16 too big'
    else:
        ok = True
        reason = f'FAT32: MaxCluster {clusters} >= 65525 -> EDK2 OK (FsVer={fsver}, ExtFlags=0x{extflags:04x})'
        if fsver != 0:
            ok = False; reason = 'FAT32 FsVersion != 0 -> EDK2 rejects'
        if extflags & 0x80:
            ok = False; reason = 'FAT32 ExtFlags mirroring-off -> EDK2 rejects'
    print(f'  -> BPB type={fat_type}  EDK2 mountable: {ok}  ({reason})')
    if tot32 and clusters < 65525:
        print('  !!! FAT32 BPB but cluster count < 65525: EDK2 EnhancedFatDxe returns')
        print('      EFI_VOLUME_CORRUPTED in FatOpenDevice and installs NO SimpleFileSystem')
        print('      (no error visible: exactly the device symptom).')
        print(f'  !!! fix: repack as FAT16 (>=2 KiB clusters) or FAT32 with 512 B clusters')
        for spc_try in (1, 2, 4, 8):
            c = datasec // spc_try
            print(f'      SPC={spc_try} ({spc_try*512} B/cluster) -> MaxCluster={c}')


print('P0-6 FAT geometry audit')
print()
for c in CANDIDATES:
    check(W / c)
    print()

# also scan the ramdisk-adjacent images in out/
for p in sorted((W / 'out').glob('*ramdisk*')):
    if p.is_file() and p.stat().st_size > 100000:
        check(p)
        print()
