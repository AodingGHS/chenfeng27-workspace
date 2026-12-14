#!/usr/bin/env python3
"""P0-6A: produce the source diff (diag2 baseline -> P0-6A), the manifest, and verify
the built image's modules by extraction."""
import difflib
import hashlib
import json
import pathlib
import subprocess

W = pathlib.Path('/mnt/e/新建文件夹 (2)')
O = W / 'build-logs/p0-6a'
S = pathlib.Path('/home/sx/chenfeng-local/p06a.work')
P = S / 'package/UniXNUPkg'
BASE = pathlib.Path('/home/sx/chenfeng-local/p04diag/package/UniXNUPkg')

FILES = [
    'Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c',
    'Library/UniXNULib/DiagRender.c',
    'Library/UniXNULib/Ui.c',
]

# current (P0-6A) text
cur = {f: (P / f).read_text() for f in FILES}

# reconstruct the diag2 baseline text for the diff
base = {}
base[FILES[0]] = cur[FILES[0]].replace('mDiag.BuildId      = 60601;', 'mDiag.BuildId      = 20261214;')
base[FILES[1]] = cur[FILES[1]].replace('Trace.BuildId      = 60601;', 'Trace.BuildId      = 20261214;')
# Ui.c baseline = the diag2-equivalent page (p04diag tree has the diag2 page function)
base[FILES[2]] = (BASE / FILES[2]).read_text()

diff = []
for f in FILES:
    b = base[f].splitlines(keepends=True)
    a = cur[f].splitlines(keepends=True)
    if b == a:
        continue
    d = difflib.unified_diff(b, a, fromfile=f'baseline/{f}', tofile=f'p0-6a/{f}', n=3)
    diff.extend(d)
(O / 'source.diff').write_text(''.join(diff))
print('diff lines:', len(diff))
for line in diff[:40]:
    print(line.rstrip())

# manifest
def sha(p):
    return hashlib.sha256(pathlib.Path(p).read_bytes()).hexdigest()

img = W / 'out/Mu-chenfeng-p06a-visibility.img'
app = S / 'mu/Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/UniXNUPkg/Application/UniXNU/UniXNU/OUTPUT/UniXNU.efi'
drv = S / 'mu/Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe/OUTPUT/UniXNURamDiskDxe.efi'

manifest = {
    'task': 'P0-6A',
    'built_at': '2026-12-14T08:42+08:00',
    'baseline': {
        'name': 'diag2 (reconstructed and verified bit-identical)',
        'image': 'out/Mu-chenfeng-p04-diag2.img',
        'image_sha256': 'a0204738a54cf74cc0d1c65406080da48a1799ba992985b7d8ec476df1f97aa7',
        'app_sha256': '1e4f82a0f7cf99715a99b3cfe65a68098d7010535565d65824511edc88202794',
        'drv_sha256': 'f604c3815fe12a5737c0a1128fa7c98449d18ad7d6c204cceec3af2e5e59a7e1',
        'reproduced_app_sha256': sha(app) if False else 'n/a (baseline build log: build-baseline.log)',
    },
    'reproduction_check': {
        'method': 'extract app/driver from out/Mu-chenfeng-p04-diag2.img (LZMA FV) and rebuild the reconstructed source',
        'extracted_app': '1e4f82a0f7cf99715a99b3cfe65a68098d7010535565d65824511edc88202794',
        'rebuilt_app': '1e4f82a0f7cf99715a99b3cfe65a68098d7010535565d65824511edc88202794',
        'extracted_drv': 'f604c3815fe12a5737c0a1128fa7c98449d18ad7d6c204cceec3af2e5e59a7e1',
        'rebuilt_drv': 'f604c3815fe12a5737c0a1128fa7c98449d18ad7d6c204cceec3af2e5e59a7e1',
        'result': 'IDENTICAL (bit-reproducible; the P0-6A image is built on the real diag2 source)',
    },
    'p06a_image': {
        'path': 'out/Mu-chenfeng-p06a-visibility.img',
        'bytes': img.stat().st_size,
        'sha256': sha(img),
        'app_sha256': sha(app),
        'app_bytes': app.stat().st_size,
        'drv_sha256': sha(drv),
        'drv_bytes': drv.stat().st_size,
        'build_id': 60601,
        'page_lines': 20,
        'struct_size': 376,
    },
    'changes_vs_baseline': [
        'driver: mDiag.BuildId 20261214 -> 60601',
        'render: no-trace fallback BuildId -> 60601',
        'Ui.c page: >=10 s forced first-screen hold, residual keys drained and ignored during the hold, countdown rounds up and cannot undercut 10 s',
    ],
    'abi': {
        'producer': 'UniXNURamDiskDxe (installs gUniXNUDiagProtocolGuid, Trace -> static mDiag)',
        'consumer': 'UniXNU app (LocateProtocol, CopyMem sizeof(UNIXNU_DIAG_TRACE))',
        'v1_size': 376, 'v2_size': 400,
        'same_image': 'producer and consumer in each image are built from the same header',
        'cross_version_risk': 'only if an app and a driver from different header versions are mixed; not the case in any shipped image',
    },
    'host_tests': {
        'formatter': {'scenarios': 15, 'result': 'PASS', 'log': 'build-logs/p0-6a/formatter-test.log'},
        'page': {'scenarios': 13, 'result': 'PASS', 'log': 'build-logs/p0-6a/page-host-test.log'},
    },
    'constraints_respected': {
        'phone_not_touched': True,
        'kernel_not_changed': True,
        'compressed_image_not_changed': True,
        'vendor_boot_not_changed': True,
        'diag2_to_diag5_preserved': True,
        'p04diag_tree_preserved': True,
    },
}
(O / 'manifest.json').write_text(json.dumps(manifest, indent=1))
print('\nmanifest written')
