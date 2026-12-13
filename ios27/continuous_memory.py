"""Offline bounds only. A measured subrange does not identify a descriptor start."""
import json
from check_mr2 import BASE, MR, reconcile, span
from check_root_memory import analyze, covered

BLOCK = 2 << 20
PAGE = 4096


def verify(row, android):
    lo, hi = span(row)
    old = android["old_window"]
    if (row["label"] != "OLD-XNU" or row["runtime"] or row["mask"] != "0x80"
            or not (hi-lo == row["bytes"] == row["covered_bytes"] == row["type7_bytes"])
            or lo % PAGE or hi % PAGE):
        raise ValueError("MR2 window incomplete")
    if (span(old) != (lo, hi) or old["ram_bytes"] != hi-lo or old["reserved_bytes"]
            or old["intersecting_nodes"] or len(android["rows"]) != 58
            or covered((lo, hi), map(span, android["rows"]))):
        raise ValueError("Android reservation or RAM mismatch")
    banks = [span(r) for r in android["memory_reg"] if r["bytes"]]
    if covered((lo,hi), banks) != hi-lo:
        raise ValueError("uncovered Android bank gap")
    return lo, hi


def scenario(lo, hi, offset):
    if not 0 <= offset < BLOCK or offset % PAGE:
        raise ValueError("invalid kernel offset")
    # Model AllocateWindow only if the observed left edge is a descriptor boundary.
    start = (lo + BLOCK - 1) // BLOCK * BLOCK + offset
    length = (hi - start) // BLOCK * BLOCK
    if not 256 << 20 <= length <= 16 << 30:
        raise ValueError("window outside parser limits")
    return dict(offset=hex(offset), start=hex(start), end_exclusive=hex(start+length),
                length=length, prefix=start-lo, suffix=hi-start-length)


def measure():
    photo = reconcile((MR/"photo.txt").read_text(encoding="utf-8"))
    row, = [x for x in photo["rows"] if x["label"] == "OLD-XNU"]
    sample = (BASE/"android-20261214/root-adb.txt").read_text(encoding="utf-8-sig")
    android = analyze(sample,json.loads((BASE/"memory.json").read_bytes()))
    lo, hi = verify(row, android)
    cases = [scenario(lo,hi,i) for i in range(0,BLOCK,PAGE)]
    return dict(observed_start=hex(lo),observed_end_exclusive=hex(hi),
                android_bank_intersections=[(hex(max(a,lo)),hex(min(b,hi)))
                    for a,b in sorted(map(span,android["memory_reg"])) if a<hi and b>lo],
                offset_count=len(cases), min_length=min(x["length"] for x in cases),
                max_length=max(x["length"] for x in cases),
                historical_offset=cases[lo%BLOCK//PAGE], aligned=cases[0], last=cases[-1],
                descriptor_start_assumed=True, allocation_verified=False)
