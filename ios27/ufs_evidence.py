"""Extract the merged Android DT's UFS enablement and diff it against the board's SoC dtsi.

Evidence only: the merged tree is what Android boots; the diff shows exactly which nodes and
properties the UniXNU hardware description still lacks before UFS can be enabled here.
"""
import hashlib
import json
import sys
from pathlib import Path

from check_memory import DTBO_SHA, choose, merge
from check_sm8635 import child, dt, output, require, root, stock_fdt

MATCH = ("ufs", "qmp", "smmu")
DESTINATION = root / "build-logs/sm8635/ufs-enable/merged-ufs.json"


def properties(node):
    out = {}
    for key, value in node.properties.items():
        if isinstance(value, bytes):
            out[key] = value.hex()
        elif isinstance(value, (list, tuple)):
            out[key] = [item.hex() if isinstance(item, bytes) else item for item in value]
        else:
            out[key] = value
    return out


def main(destination: Path = DESTINATION):
    base, digest = stock_fdt()
    data = (root / "out/dtbo_stock.img").read_bytes()
    require(hashlib.sha256(data).hexdigest() == DTBO_SHA, "unexpected DTBO image")
    index, overlay = choose(data, tuple(dt.read_fdt(base).cells("qcom,msm-id")))
    merged = merge(base, overlay)
    tree = dt.read_fdt(merged)
    soc = child(tree, "soc")
    ufs = child(soc, "ufshc@1d84000")
    require(ufs.enabled(), "merged Android DT must enable UFS")

    nodes = {}
    for node in tree.walk():
        if node.name and any(key in node.name for key in MATCH):
            nodes[node.name] = properties(node)
    for key in ("ufs", "iommus", "phys", "clocks", "clock-names", "resets",
                "reset-names", "power-domains", "status", "compatible", "reg",
                "reg-names", "interrupts"):
        print(f"ufshc {key:<14} = {properties(ufs).get(key)}")
    print()
    for name, props in sorted(nodes.items()):
        print(f"node {name}: compatible={props.get('compatible')} "
              f"reg={props.get('reg')} status={props.get('status')}")

    board_dtsi = (root / "device-repos/UniXNU-sm8635-common/dts/sm8635.dtsi").read_text()
    missing = []
    for key in ("iommus", "phys", "clocks", "resets", "power-domains"):
        if key in properties(ufs) and f"{key} =" not in board_dtsi:
            missing.append(key)
    have_phy = "ufsphy" in board_dtsi
    have_smmu = "apps_smmu" in board_dtsi
    gap = dict(ufshc_properties_missing=missing, dtsi_has_ufsphy=have_phy,
               dtsi_has_apps_smmu=have_smmu,
               merged_ufs_enabled=ufs.enabled(), dtbo_index=index, base_sha256=digest)
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(json.dumps(dict(gap=gap, ufshc=properties(ufs), nodes=nodes),
                                      indent=2) + "\n")
    print()
    print("gap:", json.dumps(gap))
    return gap


if __name__ == "__main__":
    sys.exit(0 if main() else 1)
