"""Compare a saved 12,304-byte CFUM v1 property with the stock reservation report."""
import argparse
import hashlib
import json
from pathlib import Path
import struct

from reservation_audit import bounds, intersect, overlaps

REPORT = Path(__file__).resolve().parents[1]/"build-logs/sm8635/memory.json"


def parse(blob):
    # See chenfeng-handoff/DarwinBootPkg/Driver/ChenfengMap.h.
    if len(blob) != 16 + 512*24:
        raise ValueError("expected an unmodified CFUM property (12304 bytes)")
    magic, version, count, stride = struct.unpack_from("<4sIII", blob)
    if (magic,version,stride) != (b"CFUM",1,24) or not 1 <= count <= 512:
        raise ValueError("invalid or absent CFUM v1 header")
    records = []
    for i in range(count):
        a, size, kind, reserved = struct.unpack_from("<QQII",blob,16+i*stride)
        if reserved or not size or a >= 2**32 or (a|size) % 4096 or a+size >= 2**64:
            raise ValueError(f"invalid descriptor {i}")
        records.append((a, a+size, kind))
    if any(blob[16+count*stride:]) or overlaps(records):
        raise ValueError("unexpected padding or overlapping descriptors")
    return sorted(records)


def analyze(report, blob):
    descriptors = parse(blob)
    result = []
    for row in report["fixed"]:
        a, b = bounds(row)
        hits = []
        for x,y,kind in descriptors:
            hit = intersect(a,b,x,y)
            if hit:
                hits.append(dict(efi_type=kind, **hit))
        result.append(dict(name=row["name"], mode=row["mode"], static_coverage=row["coverage"],
                           bytes_without_descriptor=b-a-sum(h["bytes"] for h in hits),
                           type7_bytes=sum(h["bytes"] for h in hits if h["efi_type"] == 7),
                           intersections=hits))
    return dict(snapshot_sha256=hashlib.sha256(blob).hexdigest(), descriptors=len(descriptors),
                note="CFUM v1 records descriptors starting below 4 GiB. Absence does not prove a range is free. Check provenance separately.",
                stock_sha256=report["base_sha256"], dtbo_sha256=report["dtbo_sha256"],
                mu_sha256=report["mu_sha256"], fixed=result,
                type7_intersections=[r["name"] for r in result if r["type7_bytes"]])


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("snapshot", type=Path)
    args = cli.parse_args()
    if not args.snapshot.is_file() or args.snapshot.stat().st_size != 12304:
        cli.error("expected a saved 12304-byte property file")
    print(json.dumps(analyze(json.loads(REPORT.read_bytes()), args.snapshot.read_bytes()), indent=2))
