"""Compare stock Chenfeng DT + DTBO reservations with the local Mu table offline."""
import hashlib
import json
from pathlib import Path
import re
import struct
import subprocess
import tempfile

from check_sm8635 import child, dt, output, require, root, stock_fdt
from reservation_audit import audit, render

DTBO_SHA = "9f6cf4939ff9a508dfde6ba3034a83bd16a407652d18c06051b0cce8cb92d788"
MU = root / "chenfeng-mu/Platforms/Xiaomi/chenfengPkg/Library/MemoryMapLib/MemoryMapLib.c"
DSC = MU.parents[2] / "chenfeng.dsc"


def choose(data, msm, board=(8, 0), xiaomi=(9, 0)):
    magic, total, header, stride, count, offset, _, version = struct.unpack_from(">8I", data)
    end = offset + count * stride
    require(magic == 0xd7b7ab1e and version == 0 and stride == header == 32, "DTBO format")
    require(header <= offset < end <= total <= len(data), "DTBO table bounds")
    found = []
    for i in range(count):
        size, start = struct.unpack_from(">II", data, offset + i * stride)
        require(end <= start and size >= 40 and start + size <= total, "DTBO entry bounds")
        raw = data[start:start+size]
        require(struct.unpack_from(">II", raw) == (0xd00dfeed, size), "overlay header")
        tree = dt.read_fdt(raw)
        ids = tuple(tuple(tree.cells(k)) for k in ("qcom,msm-id", "qcom,board-id", "xiaomi,miboard-id"))
        if ids == (msm, board, xiaomi):
            found.append((i, raw))
    require(len(found) == 1, "expected one matching DTBO")
    return found[0]


def merge(base, overlay):
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        (folder/"base").write_bytes(base)
        (folder/"overlay").write_bytes(overlay)
        subprocess.run(["fdtoverlay", "-i", "base", "-o", "merged", "overlay"], cwd=tmp, check=True)
        return (folder/"merged").read_bytes()


def region(name, addr, size):
    require(0 <= addr < addr+size <= 2**64, "invalid region " + name)
    return (addr, addr+size, name)


def regions(blob):
    tree = dt.read_fdt(blob)
    mem = child(tree, "memory")
    require(dt.registers(mem) == [(0, 0)], "DRAM placeholder changed, review new memory map")
    parent = child(tree, "reserved-memory")
    require(parent.properties.get("ranges") == b"" and
            parent.scalar("#address-cells") == parent.scalar("#size-cells") == 2, "reservation format")
    fixed, dynamic, unknown = [], [], []
    offset, = struct.unpack_from(">I", blob, 16)
    while True:
        a, n = struct.unpack_from(">QQ", blob, offset)
        offset += 16
        if a == n == 0:
            break
        fixed.append(region("memreserve", a, n))
    for node in parent.children:
        if not node.enabled():
            continue
        if "reg" in node.properties:
            for a, n in dt.registers(node):
                if a == n == 0:
                    unknown.append(node.name)
                else:
                    fixed.append(region(node.name, a, n))
        else:
            size = int.from_bytes(node.properties["size"], "big")
            require(size > 0, "empty dynamic reservation")
            dynamic.append(dict(name=node.name, size=hex(size),
                                allocation_bounds=[(hex(a), hex(n)) for a,n in
                                    struct.iter_unpack(">QQ", node.properties.get("alloc-ranges", b""))]))
    return sorted(fixed), dynamic, sorted(unknown)


def mu_descriptors(text):
    section = text.split("// DDR Regions", 1)[1].split("// Other Memory Regions", 1)[0]
    rows = []
    for line in section.splitlines():
        line = line.split("//", 1)[0].strip()
        if line:
            match = re.fullmatch(r'\{\s*"([^"]+)",\s*(0x\w+),\s*(0x\w+),\s*([^}]+)\},?', line)
            require(match is not None, "unparsed Mu DDR row")
            name, addr, size, fields = match.groups()
            hob, resource, _, memory_type, _ = (s.strip() for s in fields.split(","))
            rows.append((*region(name, int(addr, 16), int(size, 16)), hob, resource, memory_type))
    require(rows and len({row[2] for row in rows}) == len(rows), "Mu DDR names")
    return sorted(rows)


def mu_ddr(text):
    return [row[:3] for row in mu_descriptors(text)]


def attributes(tree):
    nodes = child(tree, "reserved-memory").children
    refs = {n.scalar("phandle"): n.name for n in nodes if "phandle" in n.properties}
    fields = {}
    for n in nodes:
        modes = [k for k in ("no-map", "reusable") if k in n.properties]
        require(len(modes) <= 1, "contradictory flags on "+n.name)
        fields[n.name] = dict(mode=modes[0] if modes else "unspecified",
                              alignment=int.from_bytes(n.properties.get("alignment", b""), "big") or None,
                              references=[])
    for n in tree.walk():
        if "memory-region" not in n.properties:
            continue
        parts, active, ancestor = [], True, n
        while ancestor is not None:
            if ancestor.name:
                parts.append(ancestor.name)
            active = active and ancestor.enabled()
            ancestor = ancestor.parent
        for key in n.cells("memory-region"):
            if key in refs:
                fields[refs[key]]["references"].append(dict(path="/"+"/".join(reversed(parts)), enabled=active))
    return fields


def compare(fixed, mu):
    rows = []
    for a, b, name in fixed:
        hits = sorted((max(a,x), min(b,y), tag) for x,y,tag in mu if a < y and x < b)
        cursor = a
        gaps = []
        for x,y,_ in hits:
            if x > cursor:
                gaps.append([hex(cursor), hex(x)])
            cursor = max(cursor, y)
        if cursor < b:
            gaps.append([hex(cursor), hex(b)])
        rows.append(dict(name=name, start=hex(a), end_exclusive=hex(b),
                         mu_intersections=[tag for _,_,tag in hits], outside_mu_ddr_rows=gaps))
    return rows


def framebuffer(splash, dsc):
    # Transcribed from the DARWINBOOT video line in 1797123318261.jpg.
    base, row, width, height, depth = 0xe3940000, 4944, 1236, 2750, 32
    for key, value in (("Width", width), ("Height", height), ("ColorDepth", depth)):
        entries = re.findall(r"^\s*\w+\.PcdFrameBuffer"+key+r"\s*\|\s*(\d+)\s*$", dsc, re.M)
        require(entries == [str(value)], "Mu display "+key)
    require(width * depth == row * 8, "photo stride inconsistent")
    end = base + height * row
    require(base == splash[0] and end <= splash[1], "frame outside splash region")
    return dict(photo="1797123318261.jpg", width=width, height=height, depth=depth, row_bytes=row,
                start=hex(base), end_exclusive=hex(end), frame_bytes=row*height)


def main():
    base, digest = stock_fdt()
    msm = tuple(dt.read_fdt(base).cells("qcom,msm-id"))
    data = (root/"out/dtbo_stock.img").read_bytes()
    require(hashlib.sha256(data).hexdigest() == DTBO_SHA, "unexpected DTBO image")
    index, overlay = choose(data, msm)
    merged = merge(base, overlay)
    fixed, dynamic, unknown = regions(merged)
    mu_raw = MU.read_bytes()
    desc = mu_descriptors(mu_raw.decode())
    mu = [row[:3] for row in desc]
    rows = compare(fixed, mu)
    tree = dt.read_fdt(merged)
    fields = attributes(tree)
    for row in rows + dynamic:
        row.update(fields[row["name"]] if row["name"] != "memreserve" else
                   dict(mode="memreserve", alignment=None, references=[]))
    splash, = ((a,b) for a,b,name in fixed if name == "splash_region")
    require((*splash, "Display_Reserved") in mu, "display range differs from Mu")
    frame = framebuffer(splash, DSC.read_text())
    require(unknown == ["demura_region_0", "demura_region_1"], "unknown placeholders")
    ufs = child(child(tree, "soc"), "ufshc@1d84000")
    require(ufs.enabled(), "expected Android board overlay to enable UFS")
    summary = dict(msm_id=msm, dtbo_index=index, fixed=len(fixed), dynamic=len(dynamic),
                   unresolved=unknown, dram_bytes=None, runtime_verified=False,
                   android_ufs_enabled=True, outside_mu=[r["name"] for r in rows if r["outside_mu_ddr_rows"]])
    report = dict(summary=summary, base_sha256=digest, dtbo_sha256=DTBO_SHA, framebuffer=frame,
                  mu_sha256=hashlib.sha256(mu_raw).hexdigest(), fixed=rows, dynamic=dynamic,
                  note="Static table intersections only. Gaps do not establish free memory or a firmware fault.")
    report["audit"] = audit(rows, dynamic, desc)
    markdown = render(report)
    output.mkdir(parents=True, exist_ok=True)
    (output/"memory.json").write_text(json.dumps(report, indent=2)+"\n")
    (output/"memory.md").write_text(markdown, encoding="utf-8")
    print(json.dumps(summary))


if __name__ == "__main__":
    main()
