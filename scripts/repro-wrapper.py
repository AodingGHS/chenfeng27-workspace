#!/usr/bin/env python3
"""Reproduce the wrapper's argument rewriting for the storage object and show the result."""
import json, pathlib, subprocess

root = pathlib.Path('/home/sx/UniXNU/out/chenfeng/tree')
rec = json.loads((root / 'build/native-ufs/compile-command.json').read_text())
args = rec if isinstance(rec, list) else rec['arguments']

storage = root / 'refer/IOStorageFamily/IOBlockStorageDevice.cpp'
rewritten = root / 'build/native-ufs/IOBlockStorageDevice.cpp'
text = storage.read_text()
macro = 'OSDefineMetaClassAndAbstractStructors(IOBlockStorageDevice,IOService)'
replacement = (
    'OSDefineMetaClassWithInit(IOBlockStorageDevice, IOService, )\n'
    'IOBlockStorageDevice::MetaClass::MetaClass()\n'
    '    : OSMetaClass("UniXNUBlockStorageDevice", IOService::metaClass, sizeof(IOBlockStorageDevice)) {}\n'
    'OSDefineAbstractStructors(IOBlockStorageDevice, IOService)\n'
    'OSDefineOperatorMethods(IOBlockStorageDevice)')
if macro in text:
    rewritten.write_text(text.replace(macro, replacement, 1))

out = []
i = 0
while i < len(args):
    v = args[i]
    if v.endswith('NativeUfs.cpp'):
        out.append(str(rewritten)); i += 1; continue
    if v == '-o':
        out += ['-o', '/tmp/storage-check.o']; i += 2; continue
    if v in ('-MF', '-MJ'):
        i += 2; continue
    if v == '-include' and i + 1 < len(args) and args[i + 1].endswith('meta_features.h'):
        i += 2; continue
    if v == '-Werror':
        i += 1; continue
    out.append(v); i += 1

print('argc', len(out))
print(' '.join(out)[:900])
print('--- run ---')
r = subprocess.run(out, capture_output=True, text=True)
print('rc', r.returncode)
print((r.stdout + r.stderr)[:800])
