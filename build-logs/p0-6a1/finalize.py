#!/usr/bin/env python3
"""P0-6A1: source diff (P0-6A -> P0-6A1), manifest with all hashes and test results."""
import difflib
import hashlib
import json
import pathlib

W = pathlib.Path('/mnt/e/新建文件夹 (2)')
O = W / 'build-logs/p0-6a1'
BASE = pathlib.Path('/home/sx/chenfeng-local/p06a.work')
CUR = pathlib.Path('/home/sx/chenfeng-local/p06a1.work')

FILES = [
    'package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c',
    'package/UniXNUPkg/Library/UniXNULib/DiagRender.c',
    'package/UniXNUPkg/Library/UniXNULib/Ui.c',
]

diff = []
for f in FILES:
    b = (BASE / f).read_text().splitlines(keepends=True)
    a = (CUR / f).read_text().splitlines(keepends=True)
    if b == a:
        continue
    diff.extend(difflib.unified_diff(b, a, fromfile=f'p0-6a/{f}', tofile=f'p0-6a1/{f}', n=3))
(O / 'source.diff').write_text(''.join(diff))
print('diff lines:', len(diff))
print(''.join(diff[:30]))

def sha(p):
    return hashlib.sha256(pathlib.Path(p).read_bytes()).hexdigest()

img = W / 'out/Mu-chenfeng-p06a1-visibility.img'
app_built = CUR / 'mu/Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/UniXNUPkg/Application/UniXNU/UniXNU/OUTPUT/UniXNU.efi'
drv_built = CUR / 'mu/Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe/OUTPUT/UniXNURamDiskDxe.efi'
app_ext = O / 'extracted/UniXNU.efi'
drv_ext = O / 'extracted/UniXNURamDiskDxe.efi'

manifest = {
    'task': 'P0-6A1',
    'built_at': '2026-12-14T08:47+08:00',
    'derived_from': 'P0-6A staging /home/sx/chenfeng-local/p06a.work (BUILD 60601), preserved in place',
    'image': {
        'path': 'out/Mu-chenfeng-p06a1-visibility.img',
        'bytes': img.stat().st_size,
        'sha256': sha(img),
        'app': {'bytes': app_built.stat().st_size, 'sha256': sha(app_built),
                'extracted_sha256': sha(app_ext), 'extracted_matches_build': sha(app_ext) == sha(app_built)},
        'driver': {'bytes': drv_built.stat().st_size, 'sha256': sha(drv_built),
                   'extracted_sha256': sha(drv_ext), 'extracted_matches_build': sha(drv_ext) == sha(drv_built)},
        'build_id': 60602,
        'build_id_proof': 'disassembly: app mov w8,#0xecba // =60602 ; driver movk x9,#0xecba',
        'page_lines': 20,
        'struct': 'v1 (376 B), unchanged',
    },
    'change_summary': [
        'driver/render BuildId 60601 -> 60602',
        'DiagDrainKeys bounded at UNIXNU_DIAG_DRAIN_MAX=32 reads, reports count + cap flag',
        'after a capped drain a key is only accepted once ReadKeyStroke reports no-key',
        'BUILD line carries mode (G/T), drained count and cap flag (!) - still 20 lines',
        'page exit reason (1 countdown, 2 key) logged through UniXNULog',
        '120 s fallback to the manual menu is unconditional; no auto-boot',
    ],
    'host_tests': {
        'page': {'scenarios': 26, 'result': 'PASS', 'log': 'build-logs/p0-6a1/page-host-test.log',
                 'external_timeout_s': 120,
                 'covered': ['no key', 'always-key keyboard', 'queue 100 over cap', 'cap exactly at limit',
                             'key at 12 s', 'device error', 'no input device', 'text branch + always-key',
                             'first frame', '120 s countdown', 'geometry']},
        'formatter': {'scenarios': 15, 'result': 'PASS', 'log': 'build-logs/p0-6a1/formatter-test.log'},
    },
    'utf16_correction': {
        'finding': 'the P0-6A "MISSING CONTINUE TO MENU IN" was an ASCII-only check artifact',
        'evidence': 'UTF-16LE occurrences in the extracted app: CONTINUE TO MENU IN @99680, PRESS ANY KEY @99734, CONTINUE IN @98418, (any key) @98452',
        'action': 'verify script now checks both ASCII and UTF-16LE',
    },
    'constraints_respected': {
        'offline_only': True, 'phone_not_touched': True, 'no_fastboot': True,
        'vendor_boot_untouched': True, 'kernel_untouched': True, 'fat_untouched': True,
        'build_60601_preserved': True, 'diag2_diag5_preserved': True,
    },
}
(O / 'manifest.json').write_text(json.dumps(manifest, indent=1))
print('\nmanifest written')
