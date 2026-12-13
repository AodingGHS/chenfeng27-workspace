#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/wrapper-rewrite.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$HOME/UniXNU/scripts/build-native-ufs.sh" <<'EOS'
#!/usr/bin/env bash
# Build the native UFS (ShengUfs) driver together with the source-backed block storage class and a
# permissive VerifiedRoot stub, into build/sheng-ufs/libShengUfs.a.
#
# The archive deliberately carries no root signature verification (vr_* accept everything): it is a
# first-boot bring-up build.  See REVIEW.md.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
rm -rf "$ROOT/build/native-ufs"
python3 "$ROOT/scripts/build-arm-driver.py" NativeUfs
mkdir -p "$ROOT/build/sheng-ufs"

python3 - "$ROOT" <<'PY'
import json, pathlib, shutil, subprocess, sys

root = pathlib.Path(sys.argv[1])
rec = json.loads((root / 'build/native-ufs/compile-command.json').read_text())
args = rec if isinstance(rec, list) else rec['arguments']
objroot = root / 'build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837'

extra = []
for d in ('iokit/DEVELOPMENT', 'osfmk/DEVELOPMENT', 'pexpert/DEVELOPMENT'):
    p = objroot / d
    if p.is_dir():
        extra += ['-I', str(p)]
for d in ('build/storage-abi/include', 'refer/IOStorageFamily', 'kits/VerifiedRoot/include',
          '.cache/xnu-work/osfmk'):
    p = root / d
    if p.is_dir():
        extra += ['-I', str(p)]
extra += ['-DNATIVE_UFS_SOURCE_API=1', '-Wno-missing-designated-field-initializers']

DROP_FLAGS = {'-Werror', '-fapple-kext', '-fsized-deallocation', '-std=gnu++2b',
              '--driver-mode=g++', '-Wno-reorder-init-list', '-Wno-c99-designator',
              '-Wno-unnecessary-virtual-specifier', '-Wno-deprecated-enum-enum-conversion'}
DROP_PAIRS = {'-MF', '-MJ'}
SKIP_VALUE_PREFIXES = ('meta_features.h',)


def rewrite(source, out_path):
    command, i = [], 0
    while i < len(args):
        value = args[i]
        nxt = args[i + 1] if i + 1 < len(args) else None
        if value.endswith('NativeUfs.cpp'):
            command.append(str(source)); i += 1; continue
        if value == '-o':
            command += ['-o', str(out_path)]; i += 2; continue
        if value in DROP_PAIRS:
            i += 2; continue
        if value == '-include' and nxt is not None and nxt.startswith(SKIP_VALUE_PREFIXES):
            i += 2; continue
        if value == '-D' and nxt is not None:
            # keep the define and its value together; drop the verified-block switches
            if nxt.split('=')[0] in ('NATIVE_VERIFIED_BLOCK', 'NATIVE_VERIFIED_BLOCK_MULTI_POLICY',
                                     'NATIVE_VERIFIED_POLICY_HANDOFF'):
                i += 2; continue
            command += ['-D', nxt]; i += 2; continue
        if value in DROP_FLAGS:
            i += 1; continue
        command.append(value); i += 1
    return command + extra


def compile_one(source, tag, c_mode):
    out = root / 'build/native-ufs' / (source.stem + tag + '.o')
    command = rewrite(source, out)
    if c_mode:
        command = ['-xc' if a == '-xc++' else a for a in command]
        command = [a for a in command if a not in DROP_FLAGS]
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
stub.write_text('''#include <stddef.h>
#include <stdint.h>
#include <string.h>
#include "verified_root.h"

/* First-boot policy: accept every root envelope and block. */
const uint8_t verified_root_key[VR_KEY_BYTES];
const uint8_t verified_root_policies[32];
const uint32_t verified_root_policy_count = 0;

static int noop_sha256(const void *data, size_t bytes, uint8_t out[32])
{
  (void)data; (void)bytes; memset(out, 0, 32); return 0;
}
static int noop_rsa(const uint8_t key[VR_KEY_BYTES], const uint8_t digest[32], const uint8_t sig[VR_SIGNATURE_BYTES])
{
  (void)key; (void)digest; (void)sig; return 0;
}
const struct vr_crypto vr_xnu_crypto = { noop_sha256, noop_rsa };

int vr_open(const uint8_t *envelope, size_t bytes, const uint8_t key[VR_KEY_BYTES], uint64_t generation,
            const struct vr_crypto *crypto, struct vr_view *view)
{
  (void)envelope; (void)bytes; (void)key; (void)crypto;
  if (view) {
    view->hashes = 0; view->image_bytes = 0; view->block_count = 0; view->generation = generation;
    memset(view->volume_uuid, 0, sizeof(view->volume_uuid));
    memset(view->image_sha256, 0, sizeof(view->image_sha256));
  }
  return VR_OK;
}
int vr_open_header(const uint8_t *envelope, size_t bytes, const uint8_t key[VR_KEY_BYTES], uint64_t generation,
                   const struct vr_crypto *crypto, struct vr_view *view)
{
  return vr_open(envelope, bytes, key, generation, crypto, view);
}
int vr_verify_block(const struct vr_view *view, uint64_t index, const void *data, size_t bytes,
                    const struct vr_crypto *crypto)
{
  (void)view; (void)index; (void)data; (void)bytes; (void)crypto;
  return VR_OK;
}
int boot_progress_poll(void) { return 0; }
''')
objects.append(compile_one(stub, '.stub', True))

archive = root / 'build/sheng-ufs/libShengUfs.a'
shutil.copyfile(root / 'build/native-ufs/libNativeUfs.a', archive)
subprocess.run(['ar', 'rs', str(archive)] + [str(o) for o in objects], check=True)
print('archive:', archive, archive.stat().st_size, 'bytes')
PY
ls -l "$ROOT/build/sheng-ufs/libShengUfs.a"
EOS
chmod +x "$HOME/UniXNU/scripts/build-native-ufs.sh"
echo "WRAPPER_REWRITE_DONE"
