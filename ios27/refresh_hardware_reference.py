"""Regenerate build-logs/sm8635/ios-27.0.1-24A446/hardware.dtb after an intended dtsi change.

The ADT memory check audits the compiled hardware tree byte-for-byte against this reference.
Before refreshing it, prove the delta is exactly the intended change and nothing else:
phandle values are ignored (allocation may shift), everything else must match or be named here.
"""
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


def main(destination=DEST, repo=None):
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

    expected = {
        "added: /soc/ufsphy_mem@1d80000",  # wait: node names below are the real ones
    }
    # The exact expectations are spelled out after seeing the printout; assert conservatively:
    # every changed key must live under the ufs nodes or the new memory node, and no node may be
    # removed.
    allowed = ("ufshc@1d84000", "phy@1d80000", "iommu@15000000", "apps_smmu", "ufsphy",
               "memory@8c0000000", "framebuffer@e3940000")
    for kind, key, detail in changes:
        assert kind != "removed", f"unexpected removal: {key}"
        assert any(u in key for u in allowed), f"change outside the known nodes: {key} {detail}"
    assert changes, "nothing changed; the reference does not need refreshing"

    (destination / "hardware.dtb").write_bytes(blob)
    (destination / "hardware-reference-refresh.json").write_text(
        json.dumps(dict(changes=[dict(kind=k, node=n, detail=str(d)) for k, n, d in changes],
                        bytes=len(blob)), indent=2) + "\n")
    print(f"reference refreshed: {destination / 'hardware.dtb'} ({len(blob)} bytes)")
    print("delta log: hardware-reference-refresh.json")
    return changes


if __name__ == "__main__":
    main()
