"""Regenerate build-logs/sm8635/ios-27.0.1-24A446/hardware.dtb after an intended dtsi change.

The ADT memory check audits the compiled hardware tree byte-for-byte against this reference.
Before refreshing it, prove the delta is exactly the intended change and nothing else:
phandle values are ignored (allocation may shift), everything else must match or be named here.
"""
import hashlib
import json
import os
from pathlib import Path
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
DEVICE = ROOT / "device-repos/UniXNU-chenfeng27"
DEST = ROOT / "build-logs/sm8635/ios-27.0.1-24A446"
NAME = "ios-27.0.1-24A446"


def snapshot(blob, repo):
    from unixnu import devicetree as dt
    tree = dt.read_fdt(blob)
    out = {}

    def props(node):
        return {k: (v if isinstance(v, bytes) else tuple(v)) for k, v in node.properties.items()
                if k != "phandle"}

    def walk(node, path):
        out[path + node.name] = props(node)
        for child in node.children:
            walk(child, path + node.name + "/")

    walk(tree, "/")
    return out


def main(destination=DEST, repo=None, output=None):
    repo = Path(repo or os.getenv("UNIXNU_ROOT", Path.home() / "UniXNU-fork")).resolve()
    sys.path.insert(0, str(repo / "scripts"))
    from unixnu import devicetree as dt
    from unixnu.cli import parser
    from unixnu.config import Context

    with tempfile.TemporaryDirectory() as temp:
        args = ["-D", str(DEVICE), "--out", temp, "--os", NAME]
        ctx = Context(parser().parse_args(["status", *args]))
        blob = dt.compile_hardware(ctx).read_bytes()

    old = (destination / "hardware.dtb").read_bytes()
    before, after = snapshot(old, repo), snapshot(blob, repo)

    changes = []
    for key in sorted(set(before) | set(after)):
        if before.get(key) == after.get(key):
            continue
        if key in before and key not in after:
            changes.append(("removed", key, before[key]))
        elif key not in before:
            changes.append(("added", key, after[key]))
        else:
            only_b = {k: v for k, v in after[key].items() if before[key].get(k) != v}
            only_a = {k: v for k, v in before[key].items() if after[key].get(k) != v}
            changes.append(("changed", key, dict(before=only_a, after=only_b)))

    print(f"delta: {len(changes)} differences")
    for kind, key, detail in changes:
        print(f"  {kind}: {key} {detail}")

    # Only changes on the explicitly reviewed full node paths and properties may refresh the
    # reference. Leaf names are not enough: two nodes can share a leaf name under other parents.
    allowed = {
        "//soc/ufshc@1d84000": {"compatible", "reg", "reg-names", "interrupts", "iommus", "phys",
                                "clocks", "clock-names", "resets", "reset-names", "power-domains",
                                "status", "unixnu,adt-name"},
        "//soc/phy@1d80000": {"compatible", "reg", "status", "lanes-per-direction", "unixnu,adt-name"},
        "//soc/iommu@15000000": {"compatible", "reg", "status", "unixnu,adt-name"},
        "//memory@8c0000000": {"device_type", "reg"},
        "//framebuffer@e3940000": {"reg", "width", "height", "stride", "format", "compatible",
                                   "status"},
    }
    for kind, key, detail in changes:
        if kind == "removed":
            raise ValueError(f"unexpected removal: {key}")
        if key not in allowed:
            raise ValueError(f"change outside the known node paths: {key} {detail}")
        if kind == "added":
            props = set(detail)
        elif kind == "changed":
            # Inspect both sides of every changed node: properties removed on a changed node
            # must be validated too, not just the new "after" snapshot.
            props = set(detail.get("before") or {}) | set(detail.get("after") or {})
        else:
            raise ValueError(f"unexpected change kind: {kind}")
        extra = props - allowed[key]
        if extra:
            raise ValueError(f"change to unexpected properties on {key}: {sorted(extra)}")
    if not changes:
        raise ValueError("nothing changed; the reference does not need refreshing")

    old_digest = hashlib.sha256(old).hexdigest()
    new_digest = hashlib.sha256(blob).hexdigest()
    if output is None:
        print("dry run: no files written; pass --output DIR to write a candidate reference")
        print(f"candidate bytes={len(blob)} sha256={new_digest}, reference sha256={old_digest}")
        return changes
    output = Path(output).resolve()
    destination = Path(destination).resolve()
    if output == destination:
        raise ValueError("refusing to overwrite the official reference directory in place; "
                         "write a candidate to a new --output directory first")
    output.mkdir(parents=True, exist_ok=True)
    (output / "hardware.dtb").write_bytes(blob)
    (output / "hardware-reference-refresh.json").write_text(
        json.dumps(dict(changes=[dict(kind=k, node=n, detail=str(d)) for k, n, d in changes],
                        bytes=len(blob), candidate_sha256=new_digest,
                        reference_sha256=old_digest), indent=2) + "\n")
    print(f"candidate reference written: {output / 'hardware.dtb'} ({len(blob)} bytes)")
    print("official reference left untouched; compare the candidate before any manual replacement")
    return changes


if __name__ == "__main__":
    import argparse
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--destination", type=Path, default=DEST)
    ap.add_argument("--repo", type=Path, default=None)
    ap.add_argument("--output", type=Path, default=None,
                    help="directory for the candidate hardware.dtb and delta log (never the official directory)")
    ns = ap.parse_args()
    main(destination=ns.destination, repo=ns.repo, output=ns.output)
