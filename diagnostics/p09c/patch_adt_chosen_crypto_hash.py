"""Add /chosen crypto-hash-method = "sha2-384" to the stage-8 ADT (offline only).

AppleImage4 reads /chosen "crypto-hash-method" via SecureDTGetProperty; when it is
absent neither "sha1" nor "sha2-384" matches the 0xAA-filled buffer and AppleImage4
panics with:
    panic: non-sensical crypto hash method: ...

The UniXNU OS profile (profiles/os/ipados-27.0.1-24A446/profile.toml) carries this
property as ["adt"."chosen"."string"] "crypto-hash-method" = "sha2-384".  This script
inserts only that property into /chosen on the already stage-8-patched ADT, preserving
all other bytes, properties, nodes, seeds and TrustCache slots.

Usage:
    python patch_adt_chosen_crypto_hash.py SRC.adt DST.adt
"""
import hashlib
import struct
import sys
from pathlib import Path

OLD_SHA = "5acce87a61fdace9de510c1ce30820a2a490982594d7a0a06f0cd6e211a0dce8"
NEW_SHA = "6548e92b3ccf63d1eb98669b31e9c7240ae59584f327fc3aafc7ce5466049ce5"


def parse_node(data, pos, end, path=(), depth=0):
    assert depth < 64
    node_start = pos
    nprops, nchildren = struct.unpack_from("<II", data, pos)
    pos += 8
    props = []
    for _ in range(nprops):
        key = data[pos:pos + 32].split(b"\0", 1)[0].decode("ascii")
        length = struct.unpack_from("<I", data, pos + 32)[0] & 0xFFFFFF
        value_pos = pos + 36
        assert value_pos + length <= end
        props.append((key, pos, value_pos, length))
        pos += 36 + ((length + 3) & ~3)
    name = next(data[vp:vp + ln].rstrip(b"\0").decode("ascii")
                for k, _hp, vp, ln in props if k == "name")
    node_path = () if depth == 0 else path + (name,)
    children = []
    for _ in range(nchildren):
        child, pos = parse_node(data, pos, end, node_path, depth + 1)
        children.append(child)
    return {"path": node_path, "start": node_start, "nprops": nprops,
            "nchildren": nchildren, "props": props, "children": children}, pos


def walk(node):
    yield node
    for child in node["children"]:
        yield from walk(child)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def main():
    assert len(sys.argv) == 3, "SRC.adt DST.adt"
    src, dst = Path(sys.argv[1]), Path(sys.argv[2])
    old = src.read_bytes()
    assert sha(old) == OLD_SHA, f"source ADT sha {sha(old)} != {OLD_SHA}"
    root, end = parse_node(old, 0, len(old))
    assert end == len(old) and root["path"] == ()
    nodes = list(walk(root))
    chosen = [n for n in nodes if n["path"] == ("chosen",)]
    assert len(chosen) == 1
    node = chosen[0]
    names = [k for k, _hp, _vp, _ln in node["props"]]
    assert "crypto-hash-method" not in names, "property already present"
    value = b"sha2-384\0"
    new_prop = b"crypto-hash-method".ljust(32, b"\0") + struct.pack("<I", len(value)) + value
    new_prop += b"\0" * ((-len(new_prop)) % 4)
    assert len(new_prop) == 48
    # Insert at the end of the /chosen node's property list (after its last property).
    insert_at = node["start"] + 8 + sum(36 + ((ln + 3) & ~3) for _k, _hp, _vp, ln in node["props"])
    out = bytearray(old[:insert_at] + new_prop + old[insert_at:])
    struct.pack_into("<I", out, node["start"], node["nprops"] + 1)
    new = bytes(out)
    new_root, new_end = parse_node(new, 0, len(new))
    assert new_end == len(new) and len(list(walk(new_root))) == len(nodes)
    for a, b in zip(nodes, list(walk(new_root))):
        assert a["path"] == b["path"] and a["nchildren"] == b["nchildren"]
        ap = [(k, old[vp:vp + ln]) for k, _hp, vp, ln in a["props"]]
        bp = [(k, new[vp:vp + ln]) for k, _hp, vp, ln in b["props"]]
        if a["path"] == ("chosen",):
            assert len(bp) == len(ap) + 1
            assert ("crypto-hash-method", value) in bp
            assert [x for x in bp if x[0] != "crypto-hash-method"] == ap
        else:
            assert bp == ap
    digest = sha(new)
    if NEW_SHA != "PENDING":
        assert digest == NEW_SHA, f"output ADT sha {digest} != {NEW_SHA}"
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_bytes(new)
    print(f"source {src} {sha(old)} bytes={len(old)}")
    print(f"output {dst} {digest} bytes={len(new)}")
    print(f"inserted crypto-hash-method='sha2-384' at /chosen file offset {insert_at}")


if __name__ == "__main__":
    main()
