#!/usr/bin/env python3
"""Corrected EDK2 FAT mountability check.

EDK2 EnhancedFatDxe FatOpenDevice:
  - FatType = FAT32 when SectorsPerFat16 == 0, else FAT12/16
  - FAT12/16: MaxCluster >= 0xFFF5 (65525) -> EFI_VOLUME_CORRUPTED
  - FAT32:    MaxCluster <  0xFFF5 (65525) -> EFI_VOLUME_CORRUPTED
  - FAT32:    FsVersion != 0 or ExtFlags bit7 (mirroring off) -> EFI_UNSUPPORTED
  - SectorSize must be 512/1024/2048/4096; SectorsPerCluster power of two <= 128
"""
import struct
import sys


def check(path):
    d = open(path, 'rb').read(512)
    bs = struct.unpack_from('<H', d, 11)[0]
    spc = d[13]
    rsv = struct.unpack_from('<H', d, 14)[0]
    nfats = d[16]
    rootent = struct.unpack_from('<H', d, 17)[0]
    tot16 = struct.unpack_from('<H', d, 19)[0]
    spf16 = struct.unpack_from('<H', d, 22)[0]
    tot32 = struct.unpack_from('<I', d, 32)[0]
    spf32 = struct.unpack_from('<I', d, 36)[0]
    ext = struct.unpack_from('<H', d, 40)[0]
    fsver = struct.unpack_from('<H', d, 42)[0]
    sig = struct.unpack_from('<H', d, 510)[0]
    total = tot32 or tot16
    fat32 = (spf16 == 0)
    spf = spf32 if fat32 else spf16
    problems = []
    if bs not in (512, 1024, 2048, 4096):
        problems.append(f'SectorSize {bs} not 512/1K/2K/4K -> EFI_UNSUPPORTED')
    if rsv == 0:
        problems.append('ReservedSectors == 0 -> EFI_UNSUPPORTED')
    if nfats == 0:
        problems.append('NumFats == 0 -> EFI_UNSUPPORTED')
    if total == 0:
        problems.append('TotalSectors == 0 -> EFI_UNSUPPORTED')
    if sig != 0xAA55:
        problems.append(f'boot signature 0x{sig:04x} != 0xaa55 -> EFI_VOLUME_CORRUPTED')
    rootdir = ((rootent * 32) + bs - 1) // bs
    clusters = (total - (rsv + nfats * spf + rootdir)) // spc if (total and spf and spc) else 0
    if not fat32 and clusters >= 65525:
        problems.append(f'FAT12/16 with {clusters} clusters >= 65525 -> EFI_VOLUME_CORRUPTED')
    if fat32 and clusters < 65525:
        problems.append(f'FAT32 with {clusters} clusters < 65525 -> EFI_VOLUME_CORRUPTED')
    if fat32 and fsver != 0:
        problems.append('FAT32 FsVersion != 0 -> EFI_UNSUPPORTED')
    if fat32 and (ext & 0x80):
        problems.append('FAT32 ExtFlags mirroring-off -> EFI_UNSUPPORTED')
    kind = 'FAT32' if fat32 else ('FAT16' if clusters >= 4085 else 'FAT12')
    ok = not problems
    print(f'{path}: {kind} SPC={spc} ({spc*bs} B) total={total} spf={spf} clusters={clusters} '
          f'EDK2-mountable={ok}')
    for p in problems:
        print(f'   !! {p}')
    return ok


if __name__ == '__main__':
    rc = 0
    for p in sys.argv[1:]:
        if not check(p):
            rc = 1
    sys.exit(rc)
