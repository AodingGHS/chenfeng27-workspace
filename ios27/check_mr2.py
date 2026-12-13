"""Reconcile the hand-transcribed MR2 screen against the exact build and Android ranges."""
import hashlib
import json
from pathlib import Path
import re

BASE = Path(__file__).resolve().parents[1] / "build-logs/sm8635"
MR = BASE / "mr2"


def pinned(path, digest):
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError(f"capture changed, recheck MR2 pairing: {path}")
    return data


def span(row):
    return int(row["start"], 16), int(row["end_exclusive"], 16)


def reconcile(photo):
    header = pinned(MR / "MemoryReviewRows.inc",
                    "89decaea0f9a11ed4d30456015dac55c2d40b0f5782e77d959d0a773677332b1").decode()
    android = json.loads(pinned(BASE / "android-20261214/root-memory.json",
                               "3a7d2044c9db8d056666d7aa07504a81b8f4d535b7ad2733975ab5451f87c3fc"))
    ranges = [(int(a, 16), int(b, 16)) for a, b in
              re.findall(r"\{(0x\w+)ULL, (0x\w+)ULL\}", header)]
    labels = re.findall(r'L"([^"]+)"', header)
    fixed = {span(r): r for r in android["rows"] if r["kind"] == "fixed"}
    shown = ranges[:9] + [ranges[9], ranges[11]]
    if len(fixed) != 47 or set(shown + ranges[17:]) != set(fixed):
        raise ValueError("fixed ranges do not match")
    if set(ranges[:9]) != {span(r) for r in fixed.values() if r["focus"]}:
        raise ValueError("Mu gaps changed")
    lines = photo.strip().splitlines()
    if (len(lines) != 25 or not lines[0].startswith("MR2 CHENFENG") or
            lines[20] != "Other fixed TYPE7 hits=0 bytes=0" or not lines[-1].startswith("MR2 END")):
        raise ValueError("incomplete MR2 screen or unlocated extra hits")
    rows = {}
    for i, line in enumerate(lines[3:20], 1):
        index, label, total, cover, t7, mask, rt = line.split()
        lo, hi = ranges[i-1]
        size, covered, conventional = (int(n)*1024 for n in (total, cover, t7))
        bits = int(mask, 16)
        if (index != f"{i:02}" or label != labels[i-1] or hi-lo != size or
                not 0 <= conventional <= covered <= size or rt not in ("0", "1") or
                any(x % 4096 for x in (covered, conventional)) or
                bool(bits & 128) != bool(conventional) or
                bool(bits & ~128) != (covered > conventional) or
                bits.bit_count() * 4096 > covered or (rt == "1" and not covered)):
            raise ValueError(f"invalid transcription at {i}")
        row = dict(id=index, label=label, start=hex(lo), end_exclusive=hex(hi),
                   bytes=size, covered_bytes=covered, type7_bytes=conventional,
                   mask=hex(bits), runtime=rt == "1")
        if (lo, hi) in fixed:
            node = fixed[lo, hi]
            row.update(android_node=node["name"], mode=node["mode"])
        rows[label] = row

    # The shared 43 MiB must account for the entire non-type-7 part of both pools.
    demura = rows["DEMURA"]
    if demura["mask"] != "0x1" or demura["covered_bytes"] != demura["bytes"]:
        raise ValueError("Demura not fully reserved")
    left, right = span(demura)
    for label, name in (("AND-CMA", "linux,cma"), ("AND-TA", "qseecom_ta_region")):
        node, = [r for r in android["rows"] if r["name"] == name]
        row = rows[label]
        a, b = span(node)
        overlap = max(0, min(b, right)-max(a, left))
        if (span(row) != (a, b) or row["covered_bytes"] != b-a or
                row["mask"] != "0x81" or row["type7_bytes"] != b-a-overlap):
            raise ValueError(f"pool mismatch: {name}")
        row.update(android_node=name, demura_bytes=overlap)
    if sum(rows[k]["demura_bytes"] for k in ("AND-CMA", "AND-TA")) != right-left:
        raise ValueError("Demura coverage mismatch")

    a, b = span(rows["OLD-XNU"])
    if (span(android["old_window"]) != (a, b) or
            any(a < span(r)[1] and span(r)[0] < b for r in android["rows"])):
        raise ValueError("historical window intersects Android reservations")
    gaps = [rows[k] for k in labels[:9]]
    by_mode = {m: sum(r["type7_bytes"] for r in gaps if r["mode"] == m)
               for m in ("no-map", "reusable")}
    return dict(phase="Mu pre-menu, before ExitBootServices", source=lines[0],
                rows=list(rows.values()), other_fixed_count=len(ranges)-17,
                other_fixed_type7_bytes=0, gap_type7_bytes_by_mode=by_mode,
                gap_undescribed_bytes=sum(r["bytes"]-r["covered_bytes"] for r in gaps),
                fixed_type7_bytes=sum(r["type7_bytes"] for r in rows.values()
                                      if span(r) in fixed))


if __name__ == "__main__":
    result = reconcile((MR / "photo.txt").read_text(encoding="utf-8"))
    (MR / "result.json").write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    print({k: v for k, v in result.items() if k != "rows"})
