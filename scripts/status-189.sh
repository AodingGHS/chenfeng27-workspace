#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-189.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 189. 第二阶段推进：/memory 节点补齐，ADT 正式生成（2026-12-14 05:00）

按四步走第二阶段推进，清掉交接文档里两个硬阻塞之一（/memory 节点缺失）。

### 1. /memory 节点（H3 解决）

`chenfeng27.dts` 补入根级 memory 节点，锚定 MR3 实测窗口：

```
memory@8c0000000 { device_type = "memory"; reg = <0x8 0xc0000000 0x0 0x20000000>; }
```

- 地址 `0x8c0000000` 是 36 位，须拆两 cell（`0x8`/`0xc0000000`）；初版误写单 cell 被 dtc 截断成
  `0xc0000000`，已修正并刷新参考。
- `measure_mr3()` 证明该 8 GiB 窗口 `[0x8c0000000, 0xac0000000)` 与所有 Android 保留区**零重叠**
  （首个保留区 `0xaeef00000` 在窗口之后）；`android_reserved_union_in_descriptor` 272.8 MiB 全在尾段。
- `check_adt_memory.py` 基线从「预期 ADT 生成失败」改为「生成成功 + 校验 dram-base=0x8c0000000 /
  dram-size=0x20000000 + 无 darwinboot 字段」；正控制/`check_contiguous` 先剥掉基线节点再放合成候选。
- `diagnostic_identity` 承认 profile 新增的 `roots`/`extra_args` 机制键。

结果：**`check_adt_memory.py` exit 0**，`baseline_adt_generated=true`。其余离线检查全绿（34 项测试、
check_sm8635、check_selection 均过）。

### 2. 加载器布局 dump（step-1 进行中）

- 新增 `ios27/dump_macho_layout.py`：解析 Mach-O 头/Load Commands，移植 DarwinBoot.c
  `ParseKernelHeader` 的 11 项验收判据（magic/cpu/subtype/filetype/入口可执行/4 KiB 对齐/无段重叠/
  跨度 ≤ 256 MiB-2 MiB 等）。对旧对照 kernel.macho 验证 `accepted=true`（与已知「通过」一致）。
- 修复了 dumper 的 `LC_SEGMENT_64` 字段解析 bug（maxprot/initprot/nsects 是 u32 非 u64）。
- 已把布局 dump 内联进 `prelink-logged.py`，run `49160421300` 构建完成后即可从 prelink.log 提取
  新 kernel.macho 的真实布局，喂给 `check_loader_header.py` 对照。

### 3. 顺带修复

- feeds pin 升至 `d7b53b9`（本地 SoC 与 CI 对齐）；
- `check_ci_identity.py` 的 `sm8635` 改查源仓库名（commit 由 check_selection 离线把关），
  `test_ci_identity` 的 `policy_matches` 断言随策略重生成更新；
- 绿日志另存 `build-logs/ci-macos/iphone-24A446-green.log`，`run.log` 恢复为历史 iPad 日志。

### 当前 HEAD

| 仓库 | HEAD |
|---|---|
| AodingGHS/UniXNU | `fdad1c3` |
| AodingGHS/UniXNU-sm8635-common | `d7b53b9` |
| AodingGHS/UniXNU-chenfeng27 | `e952f7b` |
| AodingGHS/chenfeng27-workspace | `b0cdba5` |

### 剩余（第二阶段收口）

- 等 run `49160421300` 拿新 kernel.macho 布局 → 过 `check_loader_header.py`；
- 四元组（physBase/memSize/memSizeActual/topOfKernelData）一致性核对 + 拒绝测试门禁。
'''
if '## 189.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 189 appended')
else:
    print('STATUS 189 already present')
PY
grep -c '^## 189' "$W/STATUS.md"
echo "STATUS_189_DONE"
