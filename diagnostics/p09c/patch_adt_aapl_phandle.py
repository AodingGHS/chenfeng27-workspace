"""Add Apple's AAPL,phandle alias to the P0-9B ADT /arm-io/intc node.

The pinned UniXNU fork emits the FDT spelling ``phandle``. XNU's
IODeviceTreeSupport::AddPHandle registers interrupt parents only when the node
has both ``#interrupt-cells`` and ``AAPL,phandle`` (gIODTPHandleKey). Without it
IODTFindInterruptParent returns NULL for /arm-io/timer and /arm-io/intc, then
IODTGetICellCounts(NULL) faults at the first vtable load.

This is an offline, byte-preserving ADT patch: only one property is inserted
on /arm-io/intc, with the same little-endian u32 value as its existing
``phandle``. No kernel code, fixture, trust cache, seed, or other ADT node is
changed.

Usage:
    python patch_adt_aapl_phandle.py SRC.adt DST.adt
"""
import hashlib
import struct
import sys
from pathlib import Path

OLD_SHA = "e2a0a0077a9ccf2baa76cc1143cbfbd4271f2e89fc2068e82e5a90dd1ed7f9e4"
NEW_SHA = "5acce87a61fdace9de510c1ce30820a2a490982594d7a0a06f0cd6e211a0dce8"


def parse_node(data, pos, end, path=(), depth=0):
    assert depth < 64
    node_start = pos
    nprops, nchildren = struct.unpack_from("<II", data, pos)
    pos += 8
    props = []
    for _ in range(nprops):
        key_raw = data[pos:pos + 32]
        key = key_raw.split(b"\0", 1)[0].decode("ascii")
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
    return {
        "path": node_path, "start": node_start, "nprops": nprops,
        "nchildren": nchildren, "props": props, "children": children,
        "end": pos,
    }, pos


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
    assert end == len(old), (end, len(old))
    assert root["path"] == (), root["path"]
    nodes = list(walk(root))
    intc = [n for n in nodes if n["path"] == ("arm-io", "intc")]
    assert len(intc) == 1, [n["path"] for n in nodes]
    node = intc[0]
    names = [k for k, _hp, _vp, _ln in node["props"]]
    assert "AAPL,phandle" not in names, "alias already present"
    assert "#interrupt-cells" in names and "phandle" in names, names
    phandle = next((hp, vp, ln) for k, hp, vp, ln in node["props"] if k == "phandle")
    hp, vp, ln = phandle
    assert ln == 4 and old[hp:hp + 32].startswith(b"phandle\0"), phandle
    value = old[vp:vp + 4]
    assert value == struct.pack("<I", 1), value.hex()

    # Insert the new property immediately after the existing phandle property.
    insert_at = hp + 36 + ((ln + 3) & ~3)
    key = b"AAPL,phandle".ljust(32, b"\0")
    new_prop = key + struct.pack("<I", len(value)) + value
    assert len(new_prop) == 40
    out = bytearray(old[:insert_at] + new_prop + old[insert_at:])
    struct.pack_into("<I", out, node["start"], node["nprops"] + 1)

    # Verify the patched tree: identical except the one inserted property.
    new = bytes(out)
    new_root, new_end = parse_node(new, 0, len(new))
    assert new_end == len(new)
    assert new_root["path"] == ()
    new_nodes = list(walk(new_root))
    assert len(new_nodes) == len(nodes)
    for a, b in zip(nodes, new_nodes):
        assert a["path"] == b["path"] and a["nchildren"] == b["nchildren"]
        a_props = [(k, old[vp:vp + ln]) for k, _hp, vp, ln in a["props"]]
        b_props = [(k, new[vp:vp + ln]) for k, _hp, vp, ln in b["props"]]
        if a["path"] == ("arm-io", "intc"):
            assert len(b_props) == len(a_props) + 1
            assert ("AAPL,phandle", value) in b_props
            assert [x for x in b_props if x[0] != "AAPL,phandle"] == a_props
        else:
            assert b_props == a_props

    digest = sha(new)
    if NEW_SHA != "PENDING":
        assert digest == NEW_SHA, f"output ADT sha {digest} != {NEW_SHA}"
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_bytes(new)
    print(f"source {src} {sha(old)} bytes={len(old)}")
    print(f"output {dst} {digest} bytes={len(new)}")
    print(f"inserted AAPL,phandle={value.hex()} at /arm-io/intc file offset {insert_at}")
    print(f"confirmed existing phandle={value.hex()} and #interrupt-cells present")


if __name__ == "__main__":
    main()
