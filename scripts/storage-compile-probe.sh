#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/storage-compile-probe.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
python3 - <<'PY'
import json, pathlib, shlex, subprocess, sys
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
rewritten.write_text(text.replace(macro, replacement, 1))

def run(drop_meta):
    out = []
    i = 0
    while i < len(args):
        v = args[i]
        if v.endswith('NativeUfs.cpp'):
            out.append(str(rewritten)); i += 1; continue
        if v == '-o':
            out += ['-o', '/tmp/storage-test.o']; i += 2; continue
        if v in ('-MF', '-MJ'):
            i += 2; continue
        if drop_meta and v == '-include':
            i += 2; continue
        if v == '-mgeneral-regs-only':
            i += 1; continue
        out.append(v); i += 1
    r = subprocess.run(out, capture_output=True, text=True)
    return r.returncode, (r.stdout + r.stderr)

for drop in (False, True):
    rc, out = run(drop)
    tag = 'without -include meta_features.h' if drop else 'with -include meta_features.h'
    print(f'--- {tag}: rc={rc}')
    print(out[:400].replace('\n', ' | ')[:400])
PY
echo "STORAGE_COMPILE_PROBE_DONE"
