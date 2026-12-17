"""Replay the single-descriptor MR3 capture, without treating it as an allocation."""
import json
import re
from continuous_memory import BLOCK, PAGE, verify
from check_mr2 import BASE, MR, reconcile, span
from check_root_memory import analyze, covered

HERE = BASE/"mr3"


def replay(text, sample):
    lines = text.strip().splitlines()
    if (len(lines)!=7 or lines[0]!="MR3 CHENFENG MAP=127 STRIDE=48 HITS=1"
            or lines[5:]!=["FULL LIST - PRE MENU ONLY","MR3 END - PHOTO NOW - MENU IN 120s"]):
        raise ValueError("expected one complete MR3 hit")
    m = re.fullmatch(r"01 ([0-9A-F]{12}) ([0-9A-F]{12}) 00000007 0",lines[3])
    if not m:
        raise ValueError("descriptor type, attribute or width")
    a,b = (int(x,16) for x in m.groups())
    row, = [r for r in reconcile((MR/"photo.txt").read_text())["rows"] if r["label"]=="OLD-XNU"]
    android = analyze(sample,json.loads((BASE/"memory.json").read_bytes()))
    lo,hi = verify(row,android)
    kib = (hi-lo)//1024
    if (lines[1]!=f"WINDOW {lo:X} - {hi:X}" or lines[4]!=f"KiB COVER={kib} TYPE7={kib} RT=0"
            or a%PAGE or b%PAGE or not a<=lo<hi<=b):
        raise ValueError("MR2 and MR3 coverage disagree")
    iomem = sample.split("\nIOMEM\n")[1].split("\nBOOTLOG\n")[0]
    def ranges(kind):
        return [(int(x,16),int(y,16)+1) for x,y in re.findall(
            r"^[ \t]*([0-9a-f]+)-([0-9a-f]+) : "+kind+r"$",iomem,re.M)]
    ram = ranges("System RAM")
    reserved = ranges("reserved")+list(map(span,android["rows"]))
    banks = list(map(span,android["memory_reg"]))
    size = hi-lo
    first = (a+BLOCK-1)//BLOCK*BLOCK
    cases = []
    for offset in range(0,BLOCK,PAGE):
        start = first+offset
        end = start+size
        pair = start,end
        if (end>b or covered(pair,ram)!=size or covered(pair,banks)!=size or covered(pair,reserved)):
            raise ValueError(f"candidate intersects a gap or reservation at offset {offset:#x}")
        cases.append(dict(start=hex(start),end_exclusive=hex(end),length=size,offset=hex(offset)))
    historical = cases[lo%BLOCK//PAGE]
    if span(historical)!=(lo,hi):
        raise ValueError("historical start not reproduced")
    overlapping = [max(a,x) for x,y in reserved if x<b and y>a]
    if not overlapping:
        raise ValueError("no Android reservation intersects the descriptor")
    return dict(descriptor_start=hex(a),descriptor_end_exclusive=hex(b),descriptor_bytes=b-a,
                type=7,runtime=False,window_bytes=size,leading_bytes=lo-a,trailing_bytes=b-hi,
                android_reserved_union_in_descriptor=covered((a,b),reserved),
                first_android_reservation=hex(min(overlapping)),
                offset_count=len(cases),aligned=cases[0],historical_offset=historical,last=cases[-1],
                allocation_verified=False,phase="pre-menu")


def measure_mr3():
    return replay((HERE/"photo.txt").read_text(encoding="utf-8"),
                  (BASE/"android-20261214/root-adb.txt").read_text(encoding="utf-8-sig"))


if __name__=="__main__":
    print(json.dumps(measure_mr3(),indent=2))
