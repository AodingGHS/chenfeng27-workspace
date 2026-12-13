#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-wrapper6.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$HOME/UniXNU/scripts/build-native-ufs.sh" <<'EOS'
#!/usr/bin/env bash
# Build the native UFS (ShengUfs) driver with the IOStorageFamily class and the
# VerifiedRoot runtime it links against, into one archive at the canonical path
# the kernel link expects (build/sheng-ufs/libShengUfs.a).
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
for d in ('build/storage-abi/include', 'kits/VerifiedRoot/include',
          'refer/IOStorageFamily', '.cache/xnu-work/osfmk'):
    p = root / d
    if p.is_dir():
        extra += ['-I', str(p)]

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
        elif value == '-Werror':
            pass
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

src = root / 'refer/IOStorageFamily'
kit = root / 'kits/VerifiedRoot'
objects = [compile_one(src / 'IOBlockStorageDevice.cpp', '.storage', False)]

anchor = root / 'build/native-ufs/verified_root_key.c'
anchor.write_text(
    '#include <stdint.h>\n'
    '/* Placeholder key: no signed root policy is installed for this OS profile yet. */\n'
    'const uint8_t verified_root_key[395] = { 0 };\n'
    'const uint8_t verified_root_policies[32] = { 0 };\n'
    'const uint32_t verified_root_policy_count = 0;\n'
    'int boot_progress_poll(void) { return 0; }\n')
for source, tag in ((kit / 'src/verified_root.c', '.vroot'),
                    (kit / 'adapters/xnu_crypto.c', '.vrootcrypto'),
                    (anchor, '.vrootkey')):
    objects.append(compile_one(source, tag, True))

archive = root / 'build/sheng-ufs/libShengUfs.a'
shutil.copyfile(root / 'build/native-ufs/libNativeUfs.a', archive)
subprocess.run(['ar', 'rs', str(archive)] + [str(o) for o in objects], check=True)
print('archive:', archive, archive.stat().st_size, 'bytes')
PY
ls -l "$ROOT/build/sheng-ufs/libShengUfs.a"
EOS
chmod +x "$HOME/UniXNU/scripts/build-native-ufs.sh"
echo "UFS_WRAPPER6_DONE"
