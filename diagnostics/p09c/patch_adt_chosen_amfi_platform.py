"""Add /chosen amfi-only-platform-code = <1> to the stage-11 ADT (offline only).

AppleMobileFileIntegrity's _initializeAppleMobileFileIntegrity() looks up
/chosen in IODeviceTree, reads the "amfi-only-platform-code" property, and
panics with:
    "AMFI: no amfi-only-platform-code device tree node!" @AppleMobileFileIntegrity.cpp:5508
when the property is absent.  It expects a 4-byte integer OSData value.  The
code computes allow3rdParty = (value == 0); value 1 keeps AMFI strict
(platform code only), matching the earlier UniXNU synthetic DT fixture
(build-logs/make-chenfeng-adt.py: 'Strict policy for the original AMFI:
platform code only').

Stage-14 boot reached this check after the os_log_create pin fixed the
previous prelink stub panic.  This script inserts only that property into
/chosen on the stage-11-patched ADT, preserving all other bytes, properties,
nodes, seeds and TrustCache slots.

Usage:
    python patch_adt_chosen_amfi_platform.py SRC.adt DST.adt
"""
import hashlib
import struct
import sys
from pathlib import Path

OLD_SHA = "6548e92b3ccf63d1eb98669b31e9c7240ae59584f327fc3aafc7ce5466049ce5"
NEW_SHA = "fcbfefe4fd0ee158e9c39fb397d36cba1553f0886d59134fa69106d11d525cfa"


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
    assert "amfi-only-platform-code" not in names, "property already present"
    assert "crypto-hash-method" in names, names
    value = struct.pack("<I", 1)
    new_prop = b"amfi-only-platform-code".ljust(32, b"\0") + struct.pack("<I", len(value)) + value
    assert len(new_prop) == 40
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
            assert ("amfi-only-platform-code", value) in bp
            assert [x for x in bp if x[0] != "amfi-only-platform-code"] == ap
        else:
            assert bp == ap
    digest = sha(new)
    if NEW_SHA != "PENDING":
        assert digest == NEW_SHA, f"output ADT sha {digest} != {NEW_SHA}"
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_bytes(new)
    print(f"source {src} {sha(old)} bytes={len(old)}")
    print(f"output {dst} {digest} bytes={len(new)}")
    print(f"inserted amfi-only-platform-code=<1> ({value.hex()}) at /chosen file offset {insert_at}")


if __name__ == "__main__":
    main()
