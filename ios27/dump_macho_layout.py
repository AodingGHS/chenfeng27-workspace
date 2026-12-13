"""Dump a Mach-O kernel's layout and apply DarwinBoot's ParseKernelHeader acceptance criteria.

Read-only: prints the header, load commands, computed span and entry, plus a verdict that mirrors
DarwinBoot.c ParseKernelHeader (WINDOW_SIZE = 256 MiB, 4 KiB native page). This is what CI prints
after prelink so the loader contract can be checked without uploading the binary.
"""
import argparse
import hashlib
import json
import re
import struct
import sys

MH_MAGIC_64 = 0xFEEDFACF
CPU_ARM64E = 0x0100000C
MH_EXECUTE = 2
MH_FILESET = 12
LC_SEGMENT_64 = 0x19
LC_UNIXTHREAD = 0x5
LC_FILESET_ENTRY = 0x80000035
WINDOW_SIZE = 256 << 20          # SIZE_256MB
SIZE_2MB = 2 << 20
EFI_PAGE_MASK = 0xFFF


def header_fields(data, at):
    if len(data) - at < 32:
        raise ValueError('truncated Mach-O header')
    magic, cpu, sub, ftype, ncmds, sizeofcmds, flags, _ = struct.unpack_from('<8I', data, at)
    return dict(magic=magic, cpu=cpu, sub=sub, ftype=ftype, ncmds=ncmds,
                sizeofcmds=sizeofcmds, flags=flags)


def load_commands(data, at):
    head = header_fields(data, at)
    end = at + 32 + head['sizeofcmds']
    if end > len(data):
        raise ValueError('sizeofcmds exceeds file')
    out = []
    offset = at + 32
    for _ in range(head['ncmds']):
        if end - offset < 8:
            raise ValueError('truncated load command')
        cmd, length = struct.unpack_from('<II', data, offset)
        if length < 8 or length > end - offset:
            raise ValueError('invalid load command size')
        out.append((cmd, data[offset:offset + length], offset))
        offset += length
    if offset != end:
        raise ValueError('load command count mismatch')
    return head, out


def parse_execute(data, at):
    head, commands = load_commands(data, at)
    segments, entry = [], None
    for cmd, buf, _ in commands:
        if cmd == LC_SEGMENT_64:
            if len(buf) < 72:
                raise ValueError('short LC_SEGMENT_64')
            nsects, = struct.unpack_from('<I', buf, 64)
            if nsects > (len(buf) - 72) // 80:
                raise ValueError('segment section count overflow')
            name = buf[8:24].split(b'\0', 1)[0].decode('latin1')
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from('<4Q', buf, 24)
            maxprot, initprot, nsects, flags = struct.unpack_from('<4I', buf, 56)
            # ParseKernelHeader records only segments with a nonzero vmsize and uses initprot.
            if vmsize != 0:
                segments.append(dict(name=name, address=vmaddr, size=vmsize, fileoffset=fileoff,
                                     filesize=filesize, protection=initprot))
        elif cmd == LC_UNIXTHREAD:
            if len(buf) != 288 or struct.unpack_from('<II', buf, 8) != (6, 68):
                raise ValueError('bad LC_UNIXTHREAD')
            entry = struct.unpack_from('<Q', buf, 272)[0]
    return head, segments, entry


def verdict(head, segments, entry):
    checks = {}
    checks['magic'] = head['magic'] == MH_MAGIC_64
    checks['cpu'] = head['cpu'] == CPU_ARM64E
    checks['subtype'] = (head['sub'] & 0xFFFFFF) in (0, 2)
    checks['filetype'] = head['ftype'] in (MH_EXECUTE, MH_FILESET)
    checks['has_entry'] = entry is not None
    checks['has_segments'] = bool(segments)
    if not segments:
        base = end = 0
    else:
        base = min(s['address'] for s in segments)
        end = max(s['address'] + s['size'] for s in segments)
    entry_exec = any(s['address'] <= entry < s['address'] + s['filesize'] and (s['protection'] & 4)
                     for s in segments) if entry is not None and segments else False
    overlap = False
    for i in range(len(segments)):
        for j in range(i):
            a, b = segments[i], segments[j]
            if a['address'] < b['address'] + b['size'] and b['address'] < a['address'] + a['size']:
                overlap = True
    seg_bounds = all(s['size'] <= WINDOW_SIZE and s['filesize'] <= s['size'] for s in segments)
    checks['entry_executable'] = entry_exec
    checks['entry_aligned'] = entry is not None and (entry & 3) == 0
    checks['base_page_aligned'] = (base & EFI_PAGE_MASK) == 0
    checks['no_segment_overlap'] = not overlap
    checks['segment_bounds'] = seg_bounds
    checks['span_within_window'] = (end - base) <= (WINDOW_SIZE - SIZE_2MB)
    accepted = all(checks.values())
    return dict(accepted=accepted, checks=checks, base=base, end=end, span=end - base, entry=entry)


def banner(data):
    m = re.search(rb'Darwin Kernel Version [0-9.]+[^\0]{0,240}', data)
    return m.group().decode('latin1') if m else None


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('path', type=str)
    ap.add_argument('--json', action='store_true', help='emit the full metadata as JSON')
    args = ap.parse_args()
    data = open(args.path, 'rb').read()

    at = 0
    head = header_fields(data, 0)
    member = None
    if head['ftype'] == MH_FILESET:
        # Locate the com.apple.kernel member, which ParseKernelHeader is asked to accept.
        _, commands = load_commands(data, 0)
        for cmd, buf, off in commands:
            if cmd == LC_FILESET_ENTRY:
                name_at, = struct.unpack_from('<I', buf, 24)
                ident = buf[name_at:buf.index(b'\0', name_at)].decode()
                if ident == 'com.apple.kernel':
                    member = struct.unpack_from('<Q', buf, 16)[0]  # fileoff
                    at = member
                    break
        if member is None:
            raise SystemExit('no com.apple.kernel fileset member')

    head, segments, entry = parse_execute(data, at)
    v = verdict(head, segments, entry)
    result = dict(path=args.path, bytes=len(data), sha256=hashlib.sha256(data).hexdigest(),
                  banner=banner(data), header=head, segments=segments, member_offset=member,
                  **v)
    print(json.dumps(result, indent=2))
    if not v['accepted']:
        sys.exit(1)


if __name__ == '__main__':
    main()
