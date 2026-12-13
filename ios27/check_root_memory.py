"""Compare selected, read-only ADB memory records with the pinned stock+Mu report."""
from pathlib import Path
import argparse
import hashlib
import json
import re
import struct

from reservation_audit import bounds, intersect, overlaps, union_bytes
from check_android_memory import DEFAULT, MIB, require


def covered(pair, ranges):
    a,b = pair
    return union_bytes((max(a,x),min(b,y)) for x,y in ranges if a<y and x<b)


def analyze(sample, ref):
    chunks = re.split(r"^(?:META|MEMINFO|ZONES|IOMEM|BOOTLOG|PROPERTIES|END)\s*$", sample, flags=re.M)
    _,meta,mem,zones,iomem,boot,tree,last = chunks
    device,build,slot,chip,page,kernel,ready,uid,block = meta.split()
    require((device,build,chip,ready,uid) == ("chenfeng","OS3.0.310.0.WNJCNXM","614","1","0"),
            "unexpected capture identity")
    require(ref["summary"]["msm_id"][0] == int(chip) and not last.strip(), "reference or trailer")
    page = int(page)
    props = {}
    for record in tree.split("PROP ")[1:]:
        name,_,value = record.partition("\n")
        require(name not in props, "duplicate property")
        props[name] = bytes.fromhex(value)
    for prefix in ("","reserved-memory/"):
        for key in ("#address-cells","#size-cells"):
            require(props[prefix+key] == bytes.fromhex("00000002"),"unexpected cell width")
    banks = list(struct.iter_unpack(">QQ", props["memory/reg"]))
    nonempty = [(a,a+n) for a,n in banks if n]
    require(not overlaps([(a,b,str(i)) for i,(a,b) in enumerate(nonempty)]),"memory bank overlap")
    def io(kind):
        return [(int(a,16),int(b,16)+1) for a,b in re.findall(
            r"^[ \t]*([0-9a-f]+)-([0-9a-f]+) : "+kind+r"$",iomem,re.M)]
    ram, res = io("System RAM"),io("reserved")
    require(ram and res and all(covered(pair,nonempty)==pair[1]-pair[0] for pair in ram),
            "iomem outside device tree or unavailable")
    info = {k:int(v)*1024 for k,v in re.findall(r"^(\w+):\s+(\d+) kB$",mem,re.M)}
    def pages(field):
        return sum(map(int,re.findall(r"^\s*"+field+r"\s+(\d+)$",zones,re.M))) * page
    require(pages("managed")==info["MemTotal"] and pages("cma")==info["CmaTotal"],"page counts differ")
    logs = {}
    pattern = (r"OF: reserved mem: (0x\w+)\.\.(0x\w+) \((\d+) KiB\) "
               r"(map|nomap) (reusable|non-reusable) (\S+)")
    for first,end,kib,mapping,reuse,name in re.findall(pattern,boot):
        a,b = int(first,16),int(end,16)+1
        require(b-a==int(kib)*1024 and name not in logs, "bad boot range "+name)
        mode = "no-map" if mapping=="nomap" else "reusable" if reuse=="reusable" else "unspecified"
        logs[name] = (a,b,mode)
    pools = [(int(x,16),int(n)*MIB) for x,n in re.findall(
        r"created CMA memory pool at (0x\w+), size (\d+) MiB",boot)]
    rows, all_ranges, reusable = [],[],[]
    for kind in ("fixed","dynamic"):
        for r in ref[kind]:
            name = r["name"]
            key = "reserved-memory/"+name+"/"
            require(name in logs,"missing boot record "+name)
            a,b,mode = logs[name]
            flags = [k for k in ("no-map","reusable") if key+k in props]
            require(mode==r["mode"] and flags==([] if mode=="unspecified" else [mode]), "flags "+name)
            if kind=="fixed":
                require(bounds(r)==(a,b) and props[key+"reg"]==struct.pack(">QQ",a,b-a),
                        "fixed address mismatch "+name)
            else:
                require(b-a==int(r["size"],16)==int.from_bytes(props[key+"size"],"big"),"size "+name)
                alignment = int.from_bytes(props.get(key+"alignment",b""),"big") or None
                require(alignment==r["alignment"] and a%(alignment or 1)==0,"alignment "+name)
                windows = list(struct.iter_unpack(">QQ",props[key+"alloc-ranges"]))
                require(windows==[(int(x,16),int(n,16)) for x,n in r["allocation_bounds"]] and
                        any(x<=a<b<=x+n for x,n in windows),"allocation bounds "+name)
            if mode=="reusable":
                reusable.append((a,b-a))
            hits = []
            for mu in ref["audit"]["mu_static_ddr"]:
                hit = intersect(a,b,*bounds(mu))
                if hit:
                    hits.append(dict(name=mu["name"],**hit))
            rows.append(dict(name=name,kind=kind,start=hex(a),end_exclusive=hex(b),bytes=b-a,mode=mode,
                             ram_bytes=covered((a,b),ram),reserved_bytes=covered((a,b),res),
                             mu=hits,focus=kind=="fixed" and r["coverage"]=="none"))
            all_ranges.append((a,b,name))
    require(len(logs)==len(rows) and not overlaps(all_ranges), "extra or overlapping reservations")
    require(sorted(pools)==sorted(reusable) and sum(n for _,n in pools)==info["CmaTotal"],"CMA mismatch")
    unresolved = ref["summary"]["unresolved"]
    for name in unresolved:
        require(props["reserved-memory/"+name+"/reg"]==bytes(16) and
                "failed to reserve memory for node '"+name+"'" in boot, "placeholder changed "+name)
    complete = [((a+page-1)//page*page,b//page*page) for a,b in nonempty]
    require(union_bytes(complete)==pages("present"), "DT banks vs present page count")
    excluded = [bounds(x) for x in rows if x["mode"]=="no-map" and x["kind"]=="dynamic"]
    require(all(covered(pair,res)==pair[1]-pair[0] and not covered(pair,ram) for pair in excluded),
            "dynamic no-map resources")
    require(union_bytes(ram+excluded)==pages("present"), "iomem vs zone counts")
    for row in rows:
        if row["mode"]=="no-map":
            require(row["ram_bytes"]==0,"no-map in RAM "+row["name"])
        else:
            require(row["reserved_bytes"]==row["ram_bytes"]==row["bytes"],"reservation "+row["name"])
    old = bounds(ref["audit"]["historical_21H461"]["xnu_span"])
    observed = dict(start=hex(old[0]),end_exclusive=hex(old[1]),ram_bytes=covered(old,ram),
                    reserved_bytes=covered(old,res),intersecting_nodes=[
                        n for a,b,n in all_ranges if intersect(a,b,*old)])
    return dict(device=device,build=build,kernel=kernel,slot=slot,soc=int(chip),page_bytes=page,
                block_bytes=int(block,16),ddr_size_raw=int.from_bytes(props["memory/ddr_size"],"big"),
                meminfo_bytes=info,zone_present_bytes=pages("present"),iomem_ram_bytes=union_bytes(ram),
                memory_reg=[dict(start=hex(a),end_exclusive=hex(a+n),bytes=n) for a,n in banks],
                cma_count=len(pools),zero_placeholders=unresolved,rows=rows,old_window=observed,
                mu_efi_verified=False)


def render(r):
    rows = r["rows"]
    selected = [x for x in rows if x["focus"]]
    dynamic = [x for x in rows if x["kind"]=="dynamic"]
    w = r["old_window"]
    lines = ["# 小米 Civi 4 Pro 安卓内存实测", "",
             f"设备 {r['device']}，SoC {r['soc']}，系统 {r['build']}，槽位 {r['slot']}。采于同一次安卓启动。所有结束地址均不计入区间。",
             "",f"原厂 {len(rows)-len(dynamic)} 段固定区间的起点和长度均与运行时设备树、安卓启动日志一致。{len(dynamic)} 个动态池的落点见下表，大小、对齐和允许范围通过校验。以上区间彼此不重叠。",
             "",f"内存块大小为 {r['block_bytes']//MIB} MiB。{r['cma_count']} 个 CMA 池合计 {r['meminfo_bytes']['CmaTotal']//MIB} MiB，逐个起点与大小均匹配启动日志。两个 demura 节点的 reg 均为零，日志显示预留失败。",
             "", "## Mu 静态表外的固定范围", "",
             "| 节点 | 起点 | 终点 | MiB | 属性 | System RAM 交集 MiB | reserved 交集 MiB |",
             "|---|---|---|---:|---|---:|---:|"]
    for x in selected:
        lines.append(f"| {x['name'].split('@')[0]} | {x['start']} | {x['end_exclusive']} | {x['bytes']/MIB:g} | {x['mode']} | {x['ram_bytes']/MIB:g} | {x['reserved_bytes']/MIB:g} |")
    lines += ["","System RAM 为父级范围，reserved 可为其子范围。两列不相加。no-map 区域可以不出现在该资源表中，内核启动日志仍记录其预留。", "",
              "## 安卓动态池及与 Mu 静态表的交集", "",
              "| 池 | 起点 | 终点 | KiB | Mu 表项及重合量 |","|---|---|---|---:|---|"]
    for x in dynamic:
        hits = "、".join(f"{h['name']} {h['bytes']/MIB:g} MiB" for h in x["mu"]) or "无"
        lines.append(f"| {x['name']} | {x['start']} | {x['end_exclusive']} | {x['bytes']//1024} | {hits} |")
    lines += ["", "## 容量核对", "",
              f"按 {r['page_bytes']} 字节页向内对齐运行时内存区间，合计 {r['zone_present_bytes']//r['page_bytes']:,} 页，与 zoneinfo 的 present 一致。资源表的 System RAM 少 {r['zone_present_bytes']-r['iomem_ram_bytes']:,} 字节，恰好对应独立标为 reserved 的 debug_kinfo_region。",
              "", "## 适用范围", "",
              f"旧版 XNU 声明窗口 [{w['start']}, {w['end_exclusive']}) 与安卓 System RAM 相交 {w['ram_bytes']/MIB:g} MiB，与本次启动日志中的 {len(rows)} 段预留区有 {len(w['intersecting_nodes'])} 处相交。这个历史窗口只用于比较。",
              "", "安卓与 Mu 属于不同的启动环境。静态地址重合不能证明同时占用，安卓内存图也不能证明某段在 Mu 中可分配。本次没有获得 Mu EFI 描述符。",
              "", "[只读采样](root-adb.txt) · [逐段数据](root-memory.json) · [原厂与 Mu 对照](../memory.md)"]
    return "\n".join(lines)+"\n"


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sample",nargs="?",type=Path,default=DEFAULT/"android-20261214/root-adb.txt")
    path = parser.parse_args().sample
    raw = path.read_bytes()
    reference = (DEFAULT/"memory.json").read_bytes()
    report = analyze(raw.decode("utf-8-sig").replace("\r\n","\n"),json.loads(reference))
    report.update(sample_sha256=hashlib.sha256(raw).hexdigest(),stock_report_sha256=hashlib.sha256(reference).hexdigest())
    path.with_name("root-memory.json").write_text(json.dumps(report,indent=2)+"\n",encoding="utf-8")
    path.with_name("root-memory.md").write_text(render(report),encoding="utf-8")
    print(len(report["rows"]),report["cma_count"],report["old_window"])
