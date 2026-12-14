#!/usr/bin/env python3
"""P0-6A: extract the UniXNU app + ramdisk driver from each final image (GUID-scan based)."""
import gzip, hashlib, json, lzma, struct, uuid
from pathlib import Path

W = Path('/mnt/e/新建文件夹 (2)')
OUT = W / 'build-logs/p0-6a/extracted'
OUT.mkdir(parents=True, exist_ok=True)

APP_GUID = uuid.UUID('9B665204-A133-47A2-9396-9E2B370A4E25').bytes_le
DRV_GUID = uuid.UUID('75CA63AD-FBAE-4A06-92A0-F937C671251D').bytes_le
MODS = (('UniXNU.efi', APP_GUID), ('UniXNURamDiskDxe.efi', DRV_GUID))
LZMA_GUID = uuid.UUID('ee4e5898-3914-4259-9d6e-dc7bd79403cf').bytes_le


def iter_sections(data):
    off = 0
    while off + 4 <= len(data):
        size = int.from_bytes(data[off:off + 3], 'little')
        stype = data[off + 3]
        if size in (0, 0xFFFFFF) or off + size > len(data):
            break
        yield stype, data[off:off + size]
        off += (size + 3) & ~3


def pe_from_sections(data):
    for stype, sec in iter_sections(data):
        if stype in (0x10, 0x11):
            return sec[4:]
    return None


def scan_modules(data, out):
    """Find FFS files by their GUID (works regardless of FV file ordering)."""
    for name, guid in MODS:
        if name in out:
            continue
        i = 0
        while True:
            i = data.find(guid, i)
            if i < 0:
                break
            ftype = data[i + 18]
            size = int.from_bytes(data[i + 20:i + 23], 'little')
            if ftype in (0x07, 0x09) and 24 < size < 0x400000:
                pe = pe_from_sections(data[i + 24:i + size])
                if pe and pe[:2] in (b'MZ', b'VZ'):
                    out[name] = pe
                    break
            i += 1


def decompress_fv_image(fbytes):
    """fbytes = FFS file (type 0x0B); return the decompressed inner FV or None."""
    for stype, sec in iter_sections(fbytes[24:]):
        if stype != 0x02 or sec[4:20] != LZMA_GUID:
            continue
        data_off = struct.unpack_from('<H', sec, 20)[0]
        payload = sec[data_off:]
        for fmt in (lzma.FORMAT_ALONE, lzma.FORMAT_AUTO):
            try:
                return lzma.decompress(payload, format=fmt)
            except Exception:
                pass
    return None


def parse_image(path: Path, tag: str):
    d = path.read_bytes()
    ks = struct.unpack_from('<I', d, 8)[0]
    plain = gzip.decompress(d[4096:4096 + ks])
    fd = plain[-0x300000:]
    rec = {
        'image': path.name, 'sha256': hashlib.sha256(d).hexdigest(), 'bytes': len(d),
        'kernel_gz': ks, 'plain_sha256': hashlib.sha256(plain).hexdigest(),
        'fd_sha256': hashlib.sha256(fd).hexdigest(), 'shim_bytes': len(plain) - len(fd),
    }
    mods = {}
    # outer FV: find the FV image file(s) and decompress; also scan directly
    scan_modules(fd, mods)
    hdr = struct.unpack_from('<H', fd, 0x30)[0]
    fv_len = struct.unpack_from('<Q', fd, 0x20)[0]
    off = hdr
    while off + 24 <= min(fv_len, len(fd)):
        name = fd[off:off + 16]
        if name == b'\xff' * 16:
            break
        size = int.from_bytes(fd[off + 20:off + 23], 'little')
        if size in (0, 0xFFFFFF) or off + size > len(fd):
            break
        fbytes = fd[off:off + size]
        inner = decompress_fv_image(fbytes)
        if inner:
            scan_modules(inner, mods)
            rec.setdefault('inner_fv_sha256', hashlib.sha256(inner).hexdigest())
            rec.setdefault('inner_fv_bytes', len(inner))
        off += (size + 7) & ~7
    outdir = OUT / tag
    outdir.mkdir(parents=True, exist_ok=True)
    rec['modules'] = {}
    for nm, pe in mods.items():
        (outdir / nm).write_bytes(pe)
        rec['modules'][nm] = {'bytes': len(pe), 'sha256': hashlib.sha256(pe).hexdigest()}
    return rec


def main():
    records = []
    for p in sorted((W / 'out').glob('Mu-chenfeng-p04-diag*.img')):
        tag = p.stem.replace('Mu-chenfeng-', '')
        try:
            rec = parse_image(p, tag)
        except Exception as e:
            rec = {'image': p.name, 'error': repr(e)}
        records.append(rec)
    (OUT / 'manifest.json').write_text(json.dumps(records, indent=1))
    for r in records:
        print(r['image'], r.get('sha256', '')[:16], 'inner', r.get('inner_fv_bytes'))
        for nm, m in r.get('modules', {}).items():
            print('   ', nm, m['bytes'], m['sha256'][:16])


if __name__ == '__main__':
    main()
