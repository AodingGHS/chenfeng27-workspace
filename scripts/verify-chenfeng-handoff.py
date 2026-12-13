"""Verify the staged handoff diagnostic vendor_boot, then publish it to the workspace."""
from pathlib import Path
import hashlib
import struct
import sys

if not __debug__:
    raise SystemExit("Verification needs assertions enabled")
root = Path(__file__).resolve().parents[1]
image, payload, kernel = (Path(arg).read_bytes() for arg in sys.argv[1:])
stock = (root / 'out/vendor_boot.img').read_bytes()
assert image[:8] == stock[:8] == b'VNDRBOOT' and len(image) == len(stock) == 96*1024**2
version, page, kernel_addr, ramdisk_addr, size = struct.unpack_from('<5I', image, 8)
assert (version, page, kernel_addr) == struct.unpack_from('<3I', stock, 8) == (4,4096,32768)
assert ramdisk_addr == 0x2000000 and size == len(payload) == 64*1024**2
assert image[page:page+size] == payload
for arg in (b'native-ufs-handoff=1 ', b'native-ufs-wait=3 ', b'native-ufs-root=1 '):
    assert payload.count(arg)==1
for arg in (b'native-ufs-adopt=',b'native-ufs-dma-bias=',b'native-ufs-probe='):
    assert arg not in payload
for marker in (b'CFUM missing diagnostic flag', b'CFUM v1', b'chenfeng-ufs-map'):
    assert marker in kernel, marker
final = root/'out/vendor_boot-chenfeng-handoff-check.img'
if final.exists() and final.read_bytes() != image:
    final = final.with_name(f'{final.stem}-{hashlib.sha256(image).hexdigest()[:12]}.img')
if not final.exists():
    with final.open('xb') as stream:
        stream.write(image)
assert final.read_bytes() == image
for label, data in (('kernel.macho',kernel), ('payload.img',payload), (final.name,image)):
    print(hashlib.sha256(data).hexdigest(),label)
print('PASS header v4, ramdisk address, exact payload, diagnostic arguments, kernel markers, output readback')
