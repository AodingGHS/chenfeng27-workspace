#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-vrstub.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/home/sx/UniXNU/scripts/build-native-ufs.sh')
t = p.read_text()

old = """stub = root / 'build/native-ufs/boot_stub.c'
stub.write_text('#include <stdint.h>\\nint boot_progress_poll(void) { return 0; }\\n')
objects.append(compile_one(stub, '.stub', True))"""
new = """stub = root / 'build/native-ufs/boot_stub.c'
stub.write_text('''#include <stddef.h>
#include <stdint.h>
#include <string.h>
#include "verified_root.h"

/* First-boot policy: accept every root envelope and block. The flashed userdata image is not
 * signed with the owner key, so verification is deliberately skipped here. */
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
objects.append(compile_one(stub, '.stub', True))"""
assert old in t, 'stub block'
t = t.replace(old, new, 1)
# the stub needs the VerifiedRoot headers after all
old2 = "for d in ('build/storage-abi/include', 'refer/IOStorageFamily', '.cache/xnu-work/osfmk'):"
new2 = "for d in ('build/storage-abi/include', 'refer/IOStorageFamily', 'kits/VerifiedRoot/include', '.cache/xnu-work/osfmk'):"
assert old2 in t
t = t.replace(old2, new2, 1)
p.write_text(t)
print('permissive VerifiedRoot stub added')
PY
grep -n 'VR_OK\|permissive' /home/sx/UniXNU/scripts/build-native-ufs.sh | head -4
echo "UFS_VRSTUB_DONE"
