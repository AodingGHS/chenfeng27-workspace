"""Parse kernel.macho.adt and report interrupt-related nodes / dangling phandles.

Also simulates XNU IODeviceTreeSupport::AddPHandle / FindPHandle:
  - only nodes with #interrupt-cells AND AAPL,phandle are registered as parents
  - an interrupt node's interrupt-parent must resolve through that table
"""
import struct
import sys
from pathlib import Path

path = Path(sys.argv[1] if len(sys.argv) > 1 else "out/p09a-0hh8dkb6/kernel.macho.adt")
adt = path.read_bytes()


def walk(pos, path=(), depth=0, nodes=None):
    if nodes is None:
        nodes = []
    assert depth < 64
    n, c = struct.unpack_from("<II", adt, pos)
    pos += 8
    props = {}
    for _ in range(n):
        key = adt[pos:pos + 32].split(b"\0")[0].decode("ascii", "replace")
        length = struct.unpack_from("<I", adt, pos + 32)[0] & 0xFFFFFF
        pos += 36
        assert pos + length <= len(adt) and key not in props, (key, path)
        props[key] = adt[pos:pos + length]
        pos += (length + 3) & ~3
    name = props.get("name", b"").rstrip(b"\0").decode("ascii", "replace")
    nodepath = () if depth == 0 else path + (name,)
    node = {"path": nodepath, "props": props, "children": [], "parent": None}
    nodes.append(node)
    for _ in range(c):
        child, pos = walk(pos, nodepath, depth + 1, nodes)
        child["parent"] = node
        node["children"].append(child)
    return node, pos


root, end = walk(0)
assert end == len(adt), (end, len(adt))
nodes = []
def flat(n):
    nodes.append(n)
    for ch in n["children"]:
        flat(ch)
flat(root)

def u32(b, i=0):
    return struct.unpack_from("<I", b, i)[0] if len(b) >= i + 4 else None

def pstr(node):
    return "/" + "/".join(node["path"]) if node["path"] else "/"

# Registered interrupt-parent table exactly as XNU AddPHandle fills it.
xnu_handles = {}
for n in nodes:
    if "#interrupt-cells" in n["props"] and "AAPL,phandle" in n["props"]:
        ph = u32(n["props"]["AAPL,phandle"])
        xnu_handles.setdefault(ph, []).append(pstr(n))
print(f"file={path} bytes={len(adt)} nodes={len(nodes)} xnu_aapl_phandles={xnu_handles}")
for ph, ps in xnu_handles.items():
    if len(ps) > 1:
        print("DUP_AAPL_PHANDLE", hex(ph), ps)

bad = 0
for n in nodes:
    p = n["props"]
    has_int = [k for k in p if k in ("interrupts", "apple,interrupts")]
    if not has_int:
        continue
    ip = p.get("interrupt-parent")
    ph = u32(ip) if ip and len(ip) >= 4 else None
    registered = ph in xnu_handles
    if ph is not None:
        resolved = xnu_handles.get(ph, [None])[0]
    elif "interrupt-controller" not in p:
        par = n["parent"]
        resolved = pstr(par) if par is not None else None
    else:
        resolved = None
    print("INT_NODE", pstr(n), "keys=", has_int,
          "len=", {k: len(p[k]) for k in has_int},
          "interrupt-parent=", (hex(ph) if ph is not None else None),
          "AAPL,phandle=", (hex(u32(p["AAPL,phandle"])) if "AAPL,phandle" in p else None),
          "plain_phandle=", (hex(u32(p["phandle"])) if "phandle" in p else None),
          "xnu_parent=", resolved,
          "is_controller=", "interrupt-controller" in p)
    if resolved is None:
        bad += 1
        print("  !!! XNU would resolve parent=NULL (IODTGetICellCounts(NULL) data abort)")
print("total interrupt nodes:", sum(1 for n in nodes if any(k in n["props"] for k in ("interrupts", "apple,interrupts"))),
      "unresolved:", bad)
sys.exit(1 if bad else 0)
