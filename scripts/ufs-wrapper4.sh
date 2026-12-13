#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-wrapper4.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$HOME/UniXNU/scripts/build-native-ufs.sh" <<'EOS'
#!/usr/bin/env bash
# Build the native UFS (ShengUfs) driver plus the IOStorageFamily class it
# links against, and place one archive at the canonical path the kernel link
# expects (build/sheng-ufs/libShengUfs.a).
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
for d in ('build/storage-abi/include', 'build/storage-abi/include/IOKit/storage',
          'refer/IOStorageFamily', '.cache/xnu-work/osfmk'):
    p = root / d
    if p.is_dir():
        extra += ['-I', str(p)]

def compile_one(source, tag):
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
objects = [compile_one(src / 'IOBlockStorageDevice.cpp', '.storage')]
archive = root / 'build/sheng-ufs/libShengUfs.a'
shutil.copyfile(root / 'build/native-ufs/libNativeUfs.a', archive)
subprocess.run(['ar', 'rs', str(archive)] + [str(o) for o in objects], check=True)
print('archive:', archive, archive.stat().st_size, 'bytes')
PY
ls -l "$ROOT/build/sheng-ufs/libShengUfs.a"
EOS
chmod +x "$HOME/UniXNU/scripts/build-native-ufs.sh"
echo "UFS_WRAPPER4_DONE"
