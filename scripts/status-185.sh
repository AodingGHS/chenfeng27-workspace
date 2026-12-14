#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-185.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 185. 外部代码审计 15 项问题的处置矩阵（2026-12-14 04:00）

外部 AI 审计汇总了 4 项高危/阻断、7 项中危、4 项低危。本轮按「优先处理前 4 项高危」推进，处置如下。

### 高危/阻断（4）

| # | 位置 | 问题 | 处置 |
|---|---|---|---|
| H1 | chenfeng27 `package/prelink-regression.json` | 绑 iPad 摘要 `38e6d9fa…` + 1152 替身站点，与 iOS 目标冲突，prelink 必失败 | 🔄 已触发目标构建（run `49155233248`）；拿到记录后用 `derive_prelink_policy.py --write` 重生成，再复跑验证 |
| H2 | chenfeng27 `feeds.toml` | pin `e1bedbd` 滞后于 UFS/SMMU 提交 | ✅ 已改 `1de4265`（提交 `00f7a0e`）|
| H3 | chenfeng27 `dts/chenfeng27.dts` | 缺根级 `/memory` 节点 | ⏸ 进入 payload/ADT 阶段前处理。真实值须运行时测量（MR3 候选：类型 7 描述符 `[0x8c0000000,0xb00000000)` 9 GiB，历史窗口 8 GiB）；合成树机制已在 `check_adt_memory.py` 验证，不伪造地址 |
| H4 | sm8635-common `patches/xnu-12377/series` | 引用了仅存在于 `patches/xnu/` 的 patch | ✅ 已复制到 `patches/xnu-12377/`（提交 `962df21`）|

### 中危（7）

| # | 位置 | 问题 | 处置 |
|---|---|---|---|
| M1 | chenfeng27 `scripts/fileset-reference-logged.py` | 相对 CWD 查日志路径 | ✅ 改为 `HERE.parent`（提交 `6362cac`）|
| M2 | chenfeng27 `scripts/build-platform-sleep-stub.py` | 缺 libArmCpu.a 静默 fallback 且返回 0 | ✅ 改为 `raise SystemExit`（提交 `6362cac`）|
| M3 | sm8635-common `dts/sm8635.dtsi` timer | 中断标志 `0xff08`（GICv2）应为 `0x8`（GICv3）| ⏸ GICv3 只读 bits[3:0]，运行时等价；改动会牵动 `check_sm8635` 相等断言 + 参考 DTB + feed 再 pin，与下次 SoC 变更一起批处理 |
| M4 | sm8635-common `dts/sm8635.dtsi` ufs | apps_smmu 缺中断、ufs/ufsphy 缺时钟供电 | ⏸ 已在 §184 记录；随驱动接入（`component:ShengUfs`）一起补 |
| M5 | fork `test_boot_template.py` | 全局 monkey-patch TestResult | ⏳ 待处理（fork 的 liblzma 规避提交，需收窄作用域）|
| M6 | fork `boot_template.py` | LZMA FORMAT_AUTO 回退去掉 memlimit | ⏳ 待处理（回退分支保留 memlimit）|
| M7 | fork 与 chenfeng27 的 iPhone profile 双份维护 | 易漂移 | ⏳ 待处理（在 `check_iphone.py` 增加一致性断言）|

### 低危/文档漂移（4）

| # | 位置 | 问题 | 处置 |
|---|---|---|---|
| L1 | chenfeng27 `CI.md` | 仍写「fetch 报缺 sm8635 源」 | ✅ 已更新到当前构建阶段（提交 `bf97f60`）|
| L2 | sm8635-common `README.md` | 「没有添加 IOMMU」与现状不符 | ✅ 已更新（提交 `d7b53b9`）|
| L3 | probe 作为对照组 | 其策略被原样继承进 chenfeng27，需彻底解耦 | ⏸ 只读对照，不再向目标板同步策略文件（H1 完成后即解耦）|
| L4 | workspace `AI-HANDOFF.md` §2/§3/§7.1 及目录卫生 | 旧提交/旧默认声明 | ✅ §2/§3/§7.1 已同步（提交 `bcc7b3b`）；scripts/、build-logs/ 历史脚本归档待做 |

### 当前各仓库 HEAD（本轮结束时）

| 仓库 | HEAD |
|---|---|
| AodingGHS/UniXNU | `981921a`（M5/M6 未做）|
| AodingGHS/UniXNU-sm8635-common | `d7b53b9` |
| AodingGHS/UniXNU-chenfeng27 | `bf97f60` |
| AodingGHS/UniXNU-chenfeng27-probe | `f8f3ade`（未动）|
| AodingGHS/chenfeng27-workspace | `bcc7b3b` |

### 下一步（按依赖）

1. 等 run `49155233248`：拿到 iPhone 目标 prelink 记录 → `derive_prelink_policy.py` 重生成 → 提交 → 复跑全绿（H1 收口）。
2. 处理 M5/M6（fork 测试收窄 + memlimit）与 M7（profile 一致性断言）。
3. 进入 payload/ADT 阶段时处理 H3（运行时实测内存节点）。
'''
if '## 185.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 185 appended')
else:
    print('STATUS 185 already present')
PY
grep -c '^## 185' "$W/STATUS.md"
echo "STATUS_185_DONE"
