#!/usr/bin/env python3
"""Audit every UFSHCI register offset the driver touches against the UFSHCI map."""
import pathlib, re, collections

ROOT = pathlib.Path('/home/sx/chenfeng-local/drivers/NativeUfs')
SPEC = {
    0x00: 'CAP', 0x08: 'VER', 0x20: 'IS', 0x24: 'IE', 0x30: 'HCS', 0x34: 'HCE',
    0x38: 'UECPA', 0x3c: 'UECDL', 0x40: 'UECN', 0x44: 'UECT', 0x48: 'UECDME',
    0x50: 'UTRLBA', 0x54: 'UTRLBAU', 0x58: 'UTRLDB', 0x5c: 'UTRLRSR',
    0x60: 'UTMRLBA', 0x64: 'UTMRLBAU', 0x68: 'UTMRLDB', 0x6c: 'UTMRLRSR',
    0x90: 'UICCMD', 0x94: 'UICARG1', 0x98: 'UICARG2', 0x9c: 'UICARG3',
}
# UIC / vendor extensions some controllers expose above 0xA0 are out of scope here.

found = collections.defaultdict(list)
pattern = re.compile(r'(read32|write32|hostWrite)\s*\(\s*(?:gHost\.hc|hc)\s*(?:,\s*(0x[0-9a-fA-F]+|\d+))?')
for path in sorted(ROOT.glob('*.h')) + sorted(ROOT.glob('*.cpp')):
    text = path.read_text(errors='ignore').splitlines()
    for number, line in enumerate(text, 1):
        m = pattern.search(line)
        if not m:
            continue
        raw = m.group(2)
        if raw is None:
            continue
        offset = int(raw, 0)
        found[offset].append(f'{path.name}:{number}')

print(f'{"offset":>7} {"register":<9} uses')
for offset in sorted(found):
    name = SPEC.get(offset, '??')
    where = ', '.join(found[offset][:4])
    flag = '' if offset in SPEC else '   <-- not a UFSHCI register'
    print(f'0x{offset:02x}    {name:<9} {len(found[offset]):>2}  {where}{flag}')

print()
print('registers the driver never touches:', ', '.join(
    f'{name}(0x{off:02x})' for off, name in SPEC.items() if off not in found))
