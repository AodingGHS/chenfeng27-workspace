#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-noverify-wrapper.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$HOME/UniXNU/scripts/build-native-ufs.sh" <<'EOS'
#!/usr/bin/env bash
# Build the native UFS (ShengUfs) driver plus the source-backed block storage class, with root
# signature verification turned OFF for the first boot: no VerifiedRoot objects and no
# NATIVE_VERIFIED_BLOCK define, so the kernel reads the flashed userdata image directly.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
rm -rf "$ROOT/build/native-ufs"
python3 "$ROOT/scripts/build-arm-driver.py" NativeUfs
mkdir -p "$ROOT/build/sheng-ufs"

python3 - "$ROOT" <<'PY'
import json, pathlib, shutil, subprocess, sys
root = pathlib.Path(sys.argv[1])
record = json.loads((root / 'build/native-ufs/compile-command.json').read_text())
args = record if isinstance(record, list) else record['arguments']
objroot = root / 'build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837'
extra = []
for d in ('iokit/DEVELOPMENT', 'osfmk/DEVELOPMENT', 'pexpert/DEVELOPMENT'):
    p = objroot / d
    if p.is_dir():
        extra += ['-I', str(p)]
for d in ('build/storage-abi/include', 'refer/IOStorageFamily', '.cache/xnu-work/osfmk'):
    p = root / d
    if p.is_dir():
        extra += ['-I', str(p)]
extra += ['-DNATIVE_UFS_SOURCE_API=1']

# defines and include paths of the verified-root build are dropped here
drop_defines = {'-DNATIVE_VERIFIED_BLOCK=1', '-DNATIVE_VERIFIED_BLOCK_MULTI_POLICY=1',
                '-DNATIVE_VERIFIED_POLICY_HANDOFF=1'}
verified_include = str(root / 'kits/VerifiedRoot/include')

def compile_one(source, tag, c_mode):
    out = root / 'build/native-ufs' / (source.stem + tag + '.o')
    command, i = [], 0
    while i < len(args):
        value = args[i]
        if value.endswith('NativeUfs.cpp'):
            command.append(str(source))
        elif value == '-o':
            command += ['-o', str(out)]
            i += 1
        elif value in ('-MF', '-MJ'):
            i += 1
        elif value in drop_defines:
            pass
        elif value == '-I' and i + 1 < len(args) and args[i + 1] == verified_include:
            i += 1
        elif c_mode and value == '-xc++':
            command.append('-xc')
        elif c_mode and value in ('-std=gnu++2b', '-fsized-deallocation', '-fapple-kext',
                                  '--driver-mode=g++', '-Wno-reorder-init-list',
                                  '-Wno-c99-designator', '-Wno-unnecessary-virtual-specifier',
                                  '-Wno-deprecated-enum-enum-conversion'):
            pass
        else:
            command.append(value)
        i += 1
    command += extra
    result = subprocess.run(command, capture_output=True, text=True)
    if result.returncode:
        print('compile failed for', source)
        print((result.stdout + result.stderr)[-4000:])
        raise SystemExit(1)
    print('compiled', out.name)
    return out

storage = root / 'refer/IOStorageFamily/IOBlockStorageDevice.cpp'
rewritten = root / 'build/native-ufs/IOBlockStorageDevice.cpp'
text = storage.read_text()
macro = 'OSDefineMetaClassAndAbstractStructors(IOBlockStorageDevice,IOService)'
assert macro in text, 'IOBlockStorageDevice registration macro changed'
replacement = (
    'OSDefineMetaClassWithInit(IOBlockStorageDevice, IOService, )\n'
    'IOBlockStorageDevice::MetaClass::MetaClass()\n'
    '    : OSMetaClass("UniXNUBlockStorageDevice", IOService::metaClass, sizeof(IOBlockStorageDevice)) {}\n'
    'OSDefineAbstractStructors(IOBlockStorageDevice, IOService)\n'
    'OSDefineOperatorMethods(IOBlockStorageDevice)')
rewritten.write_text(text.replace(macro, replacement, 1))

objects = [compile_one(rewritten, '.storage', False)]

stub = root / 'build/native-ufs/boot_stub.c'
stub.write_text('#include <stdint.h>\nint boot_progress_poll(void) { return 0; }\n')
objects.append(compile_one(stub, '.stub', True))

archive = root / 'build/sheng-ufs/libShengUfs.a'
shutil.copyfile(root / 'build/native-ufs/libNativeUfs.a', archive)
subprocess.run(['ar', 'rs', str(archive)] + [str(o) for o in objects], check=True)
print('archive:', archive, archive.stat().st_size, 'bytes (no verified root)')
PY
ls -l "$ROOT/build/sheng-ufs/libShengUfs.a"
EOS
chmod +x "$HOME/UniXNU/scripts/build-native-ufs.sh"
echo "UFS_NOVERIFY_WRAPPER_DONE"
