#!/usr/bin/env python3
"""Gate: fail if the FAT image would be rejected by EDK2 EnhancedFatDxe."""
import struct, sys
d = open(sys.argv[1], 'rb').read(64)
spc = d[13]; tot32 = struct.unpack_from('<I', d, 32)[0]; tot16 = struct.unpack_from('<H', d, 19)[0]
spf32 = struct.unpack_from('<I', d, 36)[0]; spf16 = struct.unpack_from('<H', d, 22)[0]
rsv = struct.unpack_from('<H', d, 14)[0]; nf = d[16]; rootent = struct.unpack_from('<H', d, 17)[0]
ext = struct.unpack_from('<H', d, 40)[0]; fsver = struct.unpack_from('<H', d, 42)[0]
total = tot32 or tot16; spf = spf32 or spf16
rootdir = ((rootent*32)+511)//512
clusters = (total - (rsv + nf*spf + rootdir)) // spc
fat32 = tot32 != 0
ok = (clusters >= 65525) if fat32 else (4085 <= clusters < 65525)
if fat32 and (fsver != 0 or (ext & 0x80)): ok = False
print(f'{sys.argv[1]}: {"FAT32" if fat32 else "FAT16"} SPC={spc} clusters={clusters} EDK2-mountable={ok}')
sys.exit(0 if ok else 1)
