#!/usr/bin/env python3
"""Extract one partition (default: vendor_boot) from an Android full-OTA payload.bin
that lives *inside* the OTA zip (payload.bin is stored uncompressed, so we seek to
the blobs directly instead of unpacking 7.3 GB).

No protobuf / payload-dumper needed: only the wire format is decoded by hand.
Every install operation is verified against its data_sha256_hash.
"""
import argparse
import bz2
import hashlib
import lzma
import struct
import sys
import zipfile

try:
    import zstandard
except ImportError:  # only needed for ZSTD ops
    zstandard = None

MAGIC = b"CrAU"

# --- protobuf wire helpers -------------------------------------------------

def rd_vint(b, p):
    shift = 0
    val = 0
    while True:
        x = b[p]
        p += 1
        val |= (x & 0x7F) << shift
        if not x & 0x80:
            return val, p
        shift += 7


def pb_fields(b):
    p = 0
    out = []
    while p < len(b):
        key, p = rd_vint(b, p)
        fno, wt = key >> 3, key & 7
        if wt == 0:
            v, p = rd_vint(b, p)
        elif wt == 2:
            n, p = rd_vint(b, p)
            v = b[p:p + n]
            p += n
        elif wt == 5:
            v = struct.unpack_from("<I", b, p)[0]
            p += 4
        elif wt == 1:
            v = struct.unpack_from("<Q", b, p)[0]
            p += 8
        else:
            raise ValueError("unsupported wire type %d" % wt)
        out.append((fno, wt, v))
    return out


def one(flds, fno, default=None):
    for f, wt, v in flds:
        if f == fno:
            return v
    return default


def many(flds, fno):
    return [v for f, wt, v in flds if f == fno]


# --- payload parsing -------------------------------------------------------

def payload_data_offset(zf, info):
    f = zf.fp
    f.seek(info.header_offset)
    hdr = f.read(30)
    if hdr[:4] != b"PK\x03\x04":
        raise SystemExit("bad zip local header")
    nlen, elen = struct.unpack_from("<HH", hdr, 26)
    return info.header_offset + 30 + nlen + elen


def parse_manifest(zf, base):
    f = zf.fp
    f.seek(base)
    hdr = f.read(24)
    if hdr[:4] != MAGIC:
        raise SystemExit("payload magic mismatch: %r" % hdr[:4])
    version, msize = struct.unpack(">QQ", hdr[4:20])
    if version != 2:
        raise SystemExit("unsupported payload version %d" % version)
    # 4 bytes between manifest_size and the manifest itself (0x10b here). The
    # manifest is confirmed to start right after them: parsing from base+24
    # consumes exactly manifest_size bytes.
    mstart = 24
    f.seek(base + mstart)
    man = f.read(msize)
    top = pb_fields(man)
    return version, msize, mstart, top


def describe(zf, base, args):
    version, msize, mstart, top = parse_manifest(zf, base)
    block = one(top, 3)
    sig_off = one(top, 4)
    sig_size = one(top, 5)
    parts = many(top, 13)
    print("payload version=%d manifest_size=%d block_size=%d sig_off=%d sig_size=%d"
          % (version, msize, block, sig_off, sig_size))
    print("partitions=%d" % len(parts))

    total = 0
    rows = []
    for pm in parts:
        pf = pb_fields(pm)
        name = one(pf, 1).decode()
        info = pb_fields(one(pf, 7, b""))
        ops = [pb_fields(o) for o in many(pf, 8)]
        sizes = [one(o, 3, 0) for o in ops]
        types = sorted(set(one(o, 1, 0) for o in ops))
        total += sum(sizes)
        rows.append((name, len(ops), sum(sizes), types,
                     one(info, 1, 0), len(one(info, 2, b"")) * 8))
    print("%-16s %5s %14s %10s %14s" % ("name", "ops", "data_length", "types", "part_size"))
    for name, nops, dlen, types, psize, hbits in rows:
        print("%-16s %5d %14d %10s %14d" % (name, nops, dlen, types, psize))
    print("total data_length=%d" % total)
    data_start = sig_off - total
    print("derived data_start=%d (manifest ends at %d; gap=%d)"
          % (data_start, base + mstart + msize, data_start - (base + mstart + msize)))
    return rows


OP_TYPES = {0: "REPLACE", 1: "REPLACE_BZ", 2: "MOVE", 3: "BSDIFF",
            4: "SOURCE_COPY", 5: "SOURCE_BSDIFF", 6: "ZERO", 7: "DISCARD",
            8: "REPLACE_XZ", 9: "PUFFDIFF", 11: "ZUCCHINI", 14: "ZSTD"}


def decompress(op_type, blob, dst_len):
    if op_type == 0:
        return blob
    if op_type == 1:
        return bz2.decompress(blob)
    if op_type == 8:
        return lzma.decompress(blob)
    if op_type == 14:
        if zstandard is None:
            raise SystemExit("ZSTD op but zstandard module missing")
        return zstandard.ZstdDecompressor().decompress(blob, max_output_size=dst_len)
    raise SystemExit("unsupported op type %d" % op_type)


def extract(zf, base, part_name, out_path):
    version, msize, mstart, top = parse_manifest(zf, base)
    info_size = zf.getinfo("payload.bin").file_size
    block = one(top, 3)
    parts = many(top, 13)
    sig_off = one(top, 4)
    sig_size = one(top, 5)
    total = 0
    target = None
    for pm in parts:
        pf = pb_fields(pm)
        ops = [pb_fields(o) for o in many(pf, 8)]
        total += sum(one(o, 3, 0) for o in ops)
        if one(pf, 1).decode() == part_name:
            target = pf
    if target is None:
        raise SystemExit("partition %s not in payload" % part_name)

    # Layout of this payload (verified against the expected partition hash):
    #   magic | version | manifest_size | sig_size(u32) | manifest |
    #   metadata signature (sig_size bytes) | data blobs | signature
    # so the blobs start right after the metadata signature.
    data_start = mstart + msize + sig_size
    pf = target
    pinfo = pb_fields(one(pf, 7, b""))
    psize = one(pinfo, 1, 0)
    ops = [pb_fields(o) for o in many(pf, 8)]
    print("%s: %d ops, partition size %d bytes, hash %s"
          % (part_name, len(ops), psize, one(pinfo, 2, b"").hex()))

    buf = bytearray(psize)
    f = zf.fp
    for i, op in enumerate(ops):
        otype = one(op, 1, 0)
        doff = one(op, 2)          # absolute offset of the blob inside payload.bin
        dlen = one(op, 3, 0)
        dst_extents = [pb_fields(e) for e in many(op, 6)]
        dhash = one(op, 8)
        f.seek(base + data_start + doff)
        blob = f.read(dlen)
        if len(blob) != dlen:
            raise SystemExit("short read on op %d" % i)
        data = decompress(otype, blob, None)
        # This payload stores sha256 of the *compressed* blob in field 8.
        if dhash is not None and hashlib.sha256(blob).digest() != dhash:
            raise SystemExit("blob hash mismatch on op %d (type %s)" % (i, OP_TYPES.get(otype)))
        off = 0
        for e in dst_extents:
            num = one(e, 1, 0)
            cnt = one(e, 2, 0)
            start = num * block
            chunk = data[off:off + cnt * block]
            buf[start:start + len(chunk)] = chunk
            off += cnt * block
        if off != len(data):
            raise SystemExit("op %d: %d decompressed bytes do not fill %d extent bytes"
                             % (i, len(data), off))
        if (i + 1) % 10 == 0 or i + 1 == len(ops):
            print("  op %d/%d %-11s %9d B -> block %d" %
                  (i + 1, len(ops), OP_TYPES.get(otype, otype), dlen, num))

    expected = one(pinfo, 2)
    if expected:
        got = hashlib.sha256(bytes(buf)).digest()
        print("partition sha256 %s (%s)" % (got.hex(), "OK" if got == expected else "MISMATCH"))
    with open(out_path, "wb") as out:
        out.write(buf)
    print("wrote %s (%d bytes)" % (out_path, len(buf)))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("zip")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("-p", "--partition", default="vendor_boot")
    ap.add_argument("-o", "--out", default=None)
    a = ap.parse_args()
    zf = zipfile.ZipFile(a.zip)
    info = zf.getinfo("payload.bin")
    base = payload_data_offset(zf, info)
    print("payload.bin inside zip: data_offset=%d size=%d" % (base, info.file_size))
    if a.list:
        describe(zf, base, a)
        return
    out = a.out or (a.partition + ".img")
    extract(zf, base, a.partition, out)


if __name__ == "__main__":
    main()
