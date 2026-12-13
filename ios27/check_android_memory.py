"""Reconcile a non-root Android ADB sample with the stock reservation report."""
import argparse
from pathlib import Path
import hashlib
import json
import re
from reservation_audit import bounds, union_bytes

MIB = 1 << 20
DEFAULT = Path(__file__).resolve().parents[1]/"build-logs/sm8635"


def require(test, reason):
    if not test:
        raise ValueError(reason)


def analyze(text, report):
    lines = text.splitlines()
    tags = ["META","MEMINFO","ZONES","BLOCKS","ACCESS","NODES","END"]
    require(lines[0] == "META" and lines[-1] == "END", "partial capture")
    pos = [lines.index(t) for t in tags]
    require(pos == sorted(pos), "section order")
    meta, mem, zones, blocks, access, nodes = [lines[i+1:j] for i,j in zip(pos,pos[1:])]
    model, build, slot, soc, page, kernel, boot, uid = meta
    require((model,build,soc,boot,uid) == ("chenfeng","OS3.0.310.0.WNJCNXM","614","1","2000"),
            "capture identity differs from stock reference or boot incomplete")
    require(report["summary"]["msm_id"][0] == int(soc), "wrong base FDT")
    page = int(page)
    info = {k:int(v) for k,v in re.findall(r"^(\w+):\s+(\d+) kB$", "\n".join(mem), re.M)}
    zone = {}
    for line in zones:
        if line.startswith("Node "):
            key = line.split()[-1]
            require(key not in zone, "unexpected duplicate zone")
            zone[key] = {}
        else:
            k,v = line.split()
            zone[key][k.rstrip(":")] = int(v)
    for field, name in [("managed","MemTotal"),("cma","CmaTotal")]:
        require(sum(z[field] for z in zone.values())*page == info[name]*1024, "zone mismatch "+field)
    live = {}
    for line in nodes:
        if line.startswith("NODE "):
            name = line[5:]
            require(name not in live,"duplicate node "+name)
            live[name] = []
        else:
            live[name].append(line)
    expected = {r["name"] for r in report["fixed"]+report["dynamic"]} | set(report["summary"]["unresolved"])
    require(expected == set(live), "different node list: "+str(expected.symmetric_difference(live)))
    pools = {}
    for kind in ["fixed","dynamic"]:
        total = 0
        for row in report[kind]:
            attrs = live[row["name"]]
            modes = [v for v in attrs if v in ("no-map","reusable")]
            wanted = [] if row["mode"] == "unspecified" else [row["mode"]]
            require(modes == wanted, "flag mismatch "+row["name"])
            require(("reg" if kind=="fixed" else "size") in attrs, "missing range property")
            if modes == ["reusable"]:
                total += row["bytes"] if kind=="fixed" else int(row["size"],16)
        pools[kind] = total
    for name in report["summary"]["unresolved"]:
        require("reg" in live[name], "no runtime reg attribute for "+name)
    ids = sorted(int(re.fullmatch(r"memory(\d+)",s)[1]) for s in blocks)
    normal = zone["Normal"]
    lo = normal["start_pfn"]*page
    hi = lo + normal["spanned"]*page
    # Conditional estimate. The Android shell cannot read block_size_bytes.
    candidates = [2**k for k in range(12,41) if lo//2**k==ids[0] and (hi-1)//2**k==ids[-1]]
    holes = []
    if len(candidates) == 1:
        step = candidates[0]
        for i in range(ids[0],ids[-1]+1):
            a,b = i*step,(i+1)*step
            if i not in ids and a < 2**32:
                segments = [(max(a,x),min(b,y)) for r in report["fixed"] if r["mode"]=="no-map"
                            for x,y in [bounds(r)] if x<b and a<y]
                holes.append(dict(index=i, start=hex(a), end_exclusive=hex(b),
                                  fully_inside_stock_nomap=union_bytes(segments)==step))
    return dict(model=model,build=build,slot=slot,soc=int(soc),kernel=kernel,page_bytes=page,
                meminfo_KiB=info,zones_pages=zone,attributes=live,access=access,
                cma_stock_bytes=pools,cma_matches=sum(pools.values())==info["CmaTotal"]*1024,
                android_block_ids=ids,conditional_block_sizes=candidates,conditional_low_holes=holes,
                normal_span=[hex(lo),hex(hi)],runtime_addresses_verified=False,mu_efi_verified=False)


def render(result, report):
    r = result
    mem = r["meminfo_KiB"]
    pools = r["cma_stock_bytes"]
    rows = [f"| {v['name']} | {v['mode']} | {v['bytes']/MIB:g} |"
            for v in report["fixed"] if v["coverage"]=="none"]
    lines = ["# Chenfeng 安卓运行时内存核对",
             "",f"系统 {r['build']}，槽位 {r['slot']}，SoC 编号 {r['soc']}，ADB UID 2000。采样见 [adb.txt](adb.txt)，逐节点数据见 [android.json](android.json)。",
             "",f"运行时目录与原厂合并设备树的 {len(r['attributes'])} 个保留区节点名称一致。47 段固定区和 11 个动态池的 no-map、reusable 标记一致。两处 demura 可见 reg 属性，值不可读。",
             "",f"MemTotal 为 {mem['MemTotal']:,} KiB，CmaTotal 为 {mem['CmaTotal']/1024:g} MiB。两者均经 zoneinfo 页数核对。原厂可复用区包括固定 {pools['fixed']/MIB:g} MiB、动态 {pools['dynamic']/MIB:g} MiB。总量{'一致' if r['cma_matches'] else '不一致'}。总量无法验证单个区间的地址或归属。",
             "", "## Mu 静态表以外的固定区间", "", "容量来自原厂设备树，标记由安卓节点目录复核。",
             "", "| 节点 | 属性 | MiB |","|---|---|---:|", *rows,
             "", "## 地址范围的条件推算", "",f"Normal 区跨度 [{r['normal_span'][0]}, {r['normal_span'][1]})，其中可能有空洞。普通 ADB 不能读取 block_size_bytes。"]
    if len(r["conditional_block_sizes"]) == 1:
        lines.append(f"假设首尾可见块分别包含该区首尾页，且块大小为二的幂，则每块为 {r['conditional_block_sizes'][0]/MIB:g} MiB。按此估计，4 GiB 以下缺少以下块编号。")
        for h in r["conditional_low_holes"]:
            lines.append(f"- memory{h['index']} 对应 [{h['start']}, {h['end_exclusive']})，{'完全' if h['fully_inside_stock_nomap'] else '未完全'}落在原厂 no-map 区域内。")
    lines += ["","[Linux 内核文档](https://docs.kernel.org/admin-guide/mm/memory-hotplug.html) 说明单个可见内存块内部也可能存在空洞。不能把块编号换算结果当作可分配地址。",
              "","## 验证边界","","没有读到运行时 reg 值、/proc/iomem、原始 FDT 或 EFI 内存图。安卓采样不能替代 Mu 的 EFI 描述符。上次 MR1 停在 no boot entry found 菜单，未取得 MR1 表格。"]
    return "\n".join(lines)+"\n"


if __name__=="__main__":
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("sample",type=Path,nargs="?",default=DEFAULT/"android-20261214/adb.txt")
    args=cli.parse_args()
    raw = args.sample.read_bytes()
    ref = (DEFAULT/"memory.json").read_bytes()
    stock = json.loads(ref)
    result = analyze(raw.decode("utf-8-sig"),stock)
    result.update(adb_sha256=hashlib.sha256(raw).hexdigest(),reference_sha256=hashlib.sha256(ref).hexdigest())
    args.sample.with_name("android.json").write_text(json.dumps(result, indent=2)+"\n",encoding="utf-8")
    args.sample.with_name("android.md").write_text(render(result,stock),encoding="utf-8")
    print(len(result["attributes"]),result["cma_stock_bytes"],result["cma_matches"],result["conditional_low_holes"])
