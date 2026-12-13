"""Interval accounting for Chenfeng. All intervals use an exclusive upper bound."""
from collections import defaultdict


def union_bytes(spans):
    cursor = total = 0
    for start, end in sorted(spans):
        if not 0 <= start < end <= 2**64:
            raise ValueError("invalid physical range")
        total += max(0, end - max(cursor, start))
        cursor = max(end, cursor)
    return total


def bounds(row):
    return int(row["start"], 16), int(row["end_exclusive"], 16)


def intersect(a, b, x, y):
    start, end = max(a, x), min(b, y)
    if start < end:
        return dict(start=hex(start), end_exclusive=hex(end), bytes=end-start)
    return None


def overlaps(entries):
    found = []
    for i, (a, b, name) in enumerate(entries):
        for x, y, other in entries[:i]:
            hit = intersect(a, b, x, y)
            if hit:
                found.append(dict(left=other, right=name, **hit))
    return found


def audit(rows, dynamic, desc):
    # The photos are observations from an older diagnostic image, not a live map.
    xnu = (0x8c007c000, 0x8c007c000 + 0x200000000)
    efi = (0xc22f1000, 0xc22f5000)
    detail, gaps, fixed = [], [], []
    by_mode = defaultdict(list)
    for row in rows:
        a, b = bounds(row)
        fixed.append((a, b, row["name"]))
        missing = [(int(x,16), int(y,16)) for x,y in row["outside_mu_ddr_rows"]]
        gaps.extend(missing)
        if missing:
            by_mode[row["mode"]].extend(missing)
        hits = []
        for x, y, name, hob, resource, kind in desc:
            hit = intersect(a,b,x,y)
            if hit:
                hits.append(dict(name=name, hob=hob, resource=resource, memory_type=kind, **hit))
        covered = union_bytes(map(bounds, hits))
        if covered + union_bytes(missing) != b-a:
            raise ValueError("inconsistent coverage for "+row["name"])
        row.update(bytes=b-a, mu_descriptors=hits, missing_bytes=b-a-covered,
                   coverage="none" if not covered else "complete" if covered == b-a else "partial")
        if any(h["memory_type"] != "Reserv" for h in hits):
            detail.append(row["name"])
    known = union_bytes((a,b) for a,b,_ in fixed)
    outside = union_bytes(gaps)
    totals = defaultdict(int)
    for pool in dynamic:
        size = int(pool["size"], 16)
        windows = [(int(x,16), int(n,16)) for x,n in pool["allocation_bounds"]]
        if not windows or any(n <= 0 or x+n > 2**64 for x,n in windows):
            raise ValueError("invalid allocation window")
        if all(x+n <= 2**32 for x,n in windows):
            group = "below_4g"
        elif all(x >= 2**32 for x,n in windows):
            group = "above_or_at_4g"
        else:
            group = "crosses_4g"
        pool["window_class"] = group
        totals[group] += size
    def context(span):
        return dict(start=hex(span[0]), end_exclusive=hex(span[1]),
                    fixed=[n for a,b,n in fixed if intersect(*span,a,b)],
                    mu=[n for a,b,n,*_ in desc if intersect(*span,a,b)])
    return dict(fixed_union_bytes=known, covered_union_bytes=known-outside,
                mu_static_ddr=[dict(name=name,start=hex(x),end_exclusive=hex(y),hob=hob,
                                    resource=resource,memory_type=kind) for x,y,name,hob,resource,kind in desc],
                missing_union_bytes=outside, missing_intervals=len(gaps),
                fully_outside=sum(r["coverage"] == "none" for r in rows),
                partially_outside=sum(r["coverage"] == "partial" for r in rows),
                missing_by_mode={k:union_bytes(v) for k,v in by_mode.items()},
                fixed_overlaps=overlaps(fixed), mu_overlaps=overlaps([r[:3] for r in desc]),
                mu_non_reserv_intersections=detail, dynamic_requested_bytes=dict(totals),
                historical_21H461=dict(xnu_span=context(xnu), efi_type4=context(efi)))


def mib(n):
    return f"{n / (1<<20):.4f}".rstrip("0").rstrip(".")


def render(report):
    a, s = report["audit"], report["summary"]
    missing = [r for r in report["fixed"] if r["missing_bytes"]]
    hist = a["historical_21H461"]
    lines = [
        "# 小米 Civi 4 Pro 内存保留区核对",
        "",
        f"暂按照片中的芯片号 {s['msm_id'][0]} 选择原厂 FDT，合并 DTBO 索引 {s['dtbo_index']}。所有地址区间含起点、不含终点。完整数据见 [memory.json](memory.json)。",
        "",
        f"原厂 {s['fixed']} 个固定区间去重后共 {mib(a['fixed_union_bytes'])} MiB，其中 {mib(a['covered_union_bytes'])} MiB 与 Mu 静态 DDR 条目相交。{a['fully_outside']} 段完全在表外，{a['partially_outside']} 段仅部分在表外。表外范围合计 **{mib(a['missing_union_bytes'])} MiB**。固定区间内部有 {len(a['fixed_overlaps'])} 对重叠，Mu 表内部有 {len(a['mu_overlaps'])} 对重叠。",
        "",
        "## 需要核对的固定保留区",
        "",
        "| 原厂节点 | 表外起点 | 终点 | MiB | 属性 | 启用的 memory-region 引用节点 |",
        "|---|---|---|---:|---|---|",
    ]
    for r in missing:
        refs = "、".join(p["path"].split("/")[-1] for p in r["references"] if p["enabled"])
        for x, y in r["outside_mu_ddr_rows"]:
            lines.append(f"| {r['name'].split('@')[0]} | {x} | {y} | {mib(int(y,16)-int(x,16))} | {r['mode']} | {refs or '未见直接引用'} |")
    lines += ["", "这里只追踪标准 memory-region 属性。没有直接引用的节点仍可能由固件或其他驱动使用。"]
    for mode, n in a["missing_by_mode"].items():
        group = [r for r in missing if r["mode"] == mode]
        refs = sum(any(p["enabled"] for p in r["references"]) for r in group)
        lines.append(f"- {mode} 共 {len(group)} 段，涉及 {mib(n)} MiB，其中 {refs} 段有启用的直接引用节点。")
    lines += ["", "优先核对 no-map 各段。对于 reusable 区域，仍需确认使用方是否已释放。", "",
              "## 地址相交与用途", "",
              "这几项同时出现在原厂固定范围和 Mu 的非 Reserv 类型条目中。"]
    for r in report["fixed"]:
        for h in r["mu_descriptors"]:
            if h["memory_type"] != "Reserv":
                lines.append(f"- {r['name']} 与 {h['name']}（{h['memory_type']}）相交于 [{h['start']}, {h['end_exclusive']})，共 {mib(h['bytes'])} MiB。")
    for entry in a["mu_static_ddr"]:
        if entry["name"] == "XBL_Ramdump":
            for r in missing:
                if r["name"].startswith("xbl_ramdump_region@") and bounds(r) != bounds(entry):
                    lines.append(f"- Mu 的 XBL_Ramdump 位于 [{entry['start']}, {entry['end_exclusive']})，原厂 xbl_ramdump_region 位于 [{r['start']}, {r['end_exclusive']})。两者范围不同，不能只按名称合并。")
    lines += ["", "两套启动环境的地址用途可能随阶段改变。重合本身无法证明存在同时写入。", "",
              "## 动态申请与启动记录", "",
              f"{s['dynamic']} 项按大小申请的区域合计 {sum(a['dynamic_requested_bytes'].values()):,} 字节。下表按允许分配的范围分类，未把申请量计入固定保留总量。",
              "", "| 允许范围 | 申请字节数 |", "|---|---:|"]
    for k, n in a["dynamic_requested_bytes"].items():
        label = {"below_4g":"低于 4 GiB", "above_or_at_4g":"4 GiB 及以上", "crosses_4g":"4 GiB 上下均可"}[k]
        lines.append(f"| {label} | {n:,} |")
    lines += ["", "两处 demura 为零值占位，/memory/reg 也为零。无法据此确定 RAM 容量或动态申请的实际地址。",
              "", "下列记录来自 [旧版 21H461 的两次拍屏](../../STATUS.md) 第 153 节，不代表 iOS 27 已启动。"]
    for k,label in (("xnu_span","当时声明的 XNU 地址窗口"), ("efi_type4","当时观测到的 EFI 类型 4 描述符")):
        v = hist[k]
        desc = "涉及 Mu 表项 " + "、".join(v["mu"]) if v["mu"] else "未落在 Mu 静态 DDR 表内"
        lines.append(f"- {label} [{v['start']}, {v['end_exclusive']})，与 {len(v['fixed'])} 段原厂固定区相交，{desc}。")
    lines += ["", "## 进一步核对", "",
              "本机 Mu 源码中，RamManagerDxe 读取 RAM 分区，扣除已有 EFI 描述符覆盖的范围，尝试把剩余部分登记为常规内存。静态 DDR 表本身无法证明运行时可用性。",
              "", "如取得同一次启动保存的完整 CFUM v1 属性，可用 [离线比对脚本](../../ios27/check_cfum.py) 检查原厂固定区与 EFI 类型 7 的交集。CFUM 只收录起点低于 4 GiB 的描述符。缺失的记录无法证明对应范围可用。高地址窗口和动态分配仍需对应的 EFI 内存图与运行时设备树。"]
    return "\n".join(lines)+"\n"
