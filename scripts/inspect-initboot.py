#!/usr/bin/env python3
"""Inspect an Android init_boot/boot image: header, ramdisk compression and cpio entries.

The point is to see what the SukiSU patch actually put into the ramdisk (ksuinit, the LKM,
any init.rc changes) so the missing userspace step can be diagnosed.
"""
import gzip
import io
import lzma
import struct
import sys

PAGE = 4096


def parse_header(blob):
    if blob[:8] != b'ANDROID!':
        raise SystemExit('not an Android boot image')
    kernel_size, ramdisk_size, os_version, header_size = struct.unpack_from('<IIII', blob, 8)
    header_version = struct.unpack_from('<I', blob, 40)[0]
    cmdline = blob[44:44 + 1536].split(b'\0', 1)[0].decode('utf-8', 'replace')
    return dict(kernel_size=kernel_size, ramdisk_size=ramdisk_size,
                header_version=header_version, header_size=header_size, cmdline=cmdline)


def decompress(data):
    if data[:2] == b'\x1f\x8b':
        return 'gzip', gzip.decompress(data)
    if data[:4] == b'\x04\x22\x4d\x18':
        try:
            import lz4.block  # type: ignore
        except ModuleNotFoundError:
            return 'lz4', None
        # Android lz4 legacy: 4-byte magic + uncompressed size, then a block
        size = struct.unpack_from('<I', data, 4)[0]
        return 'lz4', lz4.block.decompress(data[8:], uncompressed_size=size)
    if data[:4] == b'\x28\xb5\x2f\xfd':
        try:
            import zstandard  # type: ignore
        except ModuleNotFoundError:
            return 'zstd', None
        return 'zstd', zstandard.ZstdDecompressor().decompress(data)
    if data[:6] == b'\xfd7zXZ\x00':
        return 'xz', lzma.decompress(data)
    return 'raw', data


def cpio_entries(blob):
    entries = []
    offset = 0
    while True:
        if blob[offset:offset + 6] != b'070701' and blob[offset:offset + 6] != b'070702':
            break
        fields = []
        for i in range(13):
            fields.append(int(blob[offset + 6 + i * 8: offset + 14 + i * 8], 16))
        ino, mode, uid, gid, nlink, mtime, filesize = fields[:7]
        namesize = fields[11]
        name_start = offset + 110
        name = blob[name_start:name_start + namesize - 1].decode('utf-8', 'replace')
        data_start = (name_start + namesize + 3) & ~3
        entries.append((name, mode, filesize))
        offset = (data_start + filesize + 3) & ~3
        if name == 'TRAILER!!!':
            break
    return entries


def main(path):
    blob = open(path, 'rb').read()
    header = parse_header(blob)
    print('header:', header)
    start = (header['header_size'] + PAGE - 1) // PAGE * PAGE
    ramdisk = blob[start:start + header['ramdisk_size']]
    print('ramdisk bytes at offset', start, 'size', len(ramdisk))
    kind, plain = decompress(ramdisk)
    print('ramdisk compression:', kind, 'decompressed:', None if plain is None else len(plain))
    if plain is None:
        print('cannot parse cpio without the matching decompressor module')
        return
    entries = cpio_entries(plain)
    print('cpio entries:', len(entries))
    for name, mode, size in entries:
        if name in ('TRAILER!!!',):
            continue
        flag = ''
        if 'ksu' in name.lower() or 'kernel' in name.lower() or name in ('init', 'init.rc'):
            flag = '  <=='
        if mode & 0o170000 == 0o120000:
            flag += ' (symlink)'
        print(f'  {name:<40} mode={mode & 0o7777:04o} size={size}{flag}')


if __name__ == '__main__':
    main(sys.argv[1])
