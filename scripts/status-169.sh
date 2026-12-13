#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-169.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib

status = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = status.read_text(encoding='utf-8')
add = '''
## 169. 里程碑：真实 SM8635 + iPhone 27.0.1 profile 的 arm64e 内核全链路 CI 通过（2026-12-13 21:18）

run **`49113161355`**（`device_repository=AodingGHS/UniXNU-chenfeng27`、`steps=kernel`、`xcode=26.6`）
结论 **success**，全部步骤成功（`Build kernel` 与 `Summary` 均 success）。

### 与之前的区别

| 项 | 上一轮（`49111548348`）| 本轮（`49113161355`）|
|---|---|---|
| SoC 源 | 本板硬件描述（已 pin）| 同 |
| 补丁序列 | 缺 `bsd_init.c` 的 PMGR 上下文块 → `patch does not apply` | 加了**只提供上下文**的补丁（`XNU_SHENG_PMGU` 未定义，编译时消失）|
| prelink | 回归策略用 profile 的（缺站点）| 板级 `[kernel.prelink]`：`tool=scripts/prelink-logged.py`、`regression_policy=kits/chenfeng27/prelink-regression.json` |
| 结果 | failure | **success** |

### 证据（来自上传的 artifact `unixnu-chenfeng27-logs-1`）

```
wrote .../kernel/.prelink-61ie0e0k/kernel.macho (95698944 bytes)
===== prelink record ... =====
===== native_original_branches: 0 =====
```

fileset 参考内核：

```
RELEASE reference exit 2 ...   ← 首次（强制导出含 Apple 私有符号，预期）
removed 67 unavailable forced exports; linking again
RELEASE reference exit 0 ...   ← 重链成功
```

### 说明：白名单是"种子"也是实测

`package/prelink-regression.json` 先用替身内核实测的 1152 站点点做种子；本轮本板内核的记录与之**完全一致**
（没有新的缺失站点报错），说明同 XNU、同配置下布局一致。但它仍是**按布局标定的白名单**：
发布前必须用 `scripts/prelink-logged.py` 的记录重新推导，且 `required_original_branches` 为空属弱化。

### 当前仓库状态

| 仓库 | 提交 | 说明 |
|---|---|---|
| `AodingGHS/UniXNU`（fork）| `fdac5e3` | 3 处 CI 兼容修补 |
| `AodingGHS/UniXNU-sm8635-common` | `e1bedbd` | 本板硬件描述（stock FDT）+ 上下文补丁 |
| `AodingGHS/UniXNU-chenfeng27` | `f94c168` | 目标仓库：真实 SM8635、iOS 27.0.1 身份、prelink 工具与策略 |

### 尚未完成

- `dts` 只启用 CPU0、导出 intc/timer；UFS、GPU/GMU、显示、SMMU 流仍未接入；
- `[payload]`、根策略、`UNIXNU_UNIQUE_CHIP_ID` 未做（`steps=kernel` 之外）；
- 真机未操作，未验证启动；
- Linux 侧 arm64e 仍受 `__ptrauth` 限制（只能靠 CI/Apple 工具链）。
'''
if '## 169.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 169 appended')
else:
    print('STATUS 169 already present')

# ---- AI-HANDOFF.md: bring section 0, 2.1, 7 and 8 up to date ----
h = pathlib.Path('/mnt/e/新建文件夹 (2)/AI-HANDOFF.md')
t = h.read_text(encoding='utf-8')

old0 = '''**arm64e 内核在 GitHub 的 macOS runner 上已经能完整编译、链接并 prelink，CI 全绿**
（run `49105579917`，2026-12-13）。仍未开始的是：真正的 SM8635 平台源、payload/root 策略、真机启动。
全程**没有操作手机**，设备仍是已恢复的安卓状态。'''
new0 = '''**真实 SM8635 硬件描述 + iPhone 27.0.1（24A446）profile 的 arm64e 内核已在 CI 上完整编译、链接并 prelink**
（run `49113161355` 全绿，2026-12-13；此前用 SM8550 替身的 `49105579917` 也全绿）。
仍未开始：payload/根策略、UFS/GPU/显示驱动接入、真机启动。全程**没有操作手机**。'''
if old0 in t:
    t = t.replace(old0, new0, 1)
    print('AI-HANDOFF: status paragraph updated')

old_tbl = '''| 仓库 | 作用 | 当前提交 |
|---|---|---|
| `github.com/AodingGHS/UniXNU` | UniXNU 的 fork，带 3 处 CI 兼容修补（见 §5）| `fdac5e3` |
| `github.com/AodingGHS/UniXNU-chenfeng27-probe` | **诊断替身**：复用 SM8550 的 SoC 源，只为把编译/pipeline 跑通 | `f8f3ade` |
| `github.com/AodingGHS/UniXNU-chenfeng27` | 目标仓库（SM8635），缺 SoC 源，`unixnu fetch` 会停 | `35fc5b3` |'''
new_tbl = '''| 仓库 | 作用 | 当前提交 |
|---|---|---|
| `github.com/AodingGHS/UniXNU` | UniXNU 的 fork，带 3 处 CI 兼容修补（见 §5）| `fdac5e3` |
| `github.com/AodingGHS/UniXNU-chenfeng27-probe` | **诊断替身**：复用 SM8550 的 SoC 源 | `f8f3ade` |
| `github.com/AodingGHS/UniXNU-sm8635-common` | **本板真实 SM8635 硬件描述**（civo stock FDT）+ 上下文补丁 | `e1bedbd` |
| `github.com/AodingGHS/UniXNU-chenfeng27` | **目标仓库**：真实 SM8635 + iPhone 27.0.1 身份 + prelink 工具/策略，CI 已全绿 | `f94c168` |'''
if old_tbl in t:
    t = t.replace(old_tbl, new_tbl, 1)
    print('AI-HANDOFF: repository table updated')

old_rep = '''| `device_repository` | `AodingGHS/UniXNU-chenfeng27-probe` |'''
new_rep = '''| `device_repository` | `AodingGHS/UniXNU-chenfeng27`（目标）或 `...-probe`（替身）|'''
if old_rep in t:
    t = t.replace(old_rep, new_rep, 1)
    print('AI-HANDOFF: workflow parameter updated')

old_risk = '''| **SM8635 平台源** | ✅ 已找到并接入 | **`WaLymT/UniXNU-sm8635-common`** @ `e5e55fc0…`（不在 UniXNU 组织下；配套设备仓库 `WaLymT/UniXNU-peridot`）。目标仓库已 pin 该 feed，本地 `defconfig` 通过 |'''
new_risk = '''| **SM8635 平台源** | ✅ 已接入并跑通 | 本工作区的硬件描述（`AodingGHS/UniXNU-sm8635-common` @ `e1bedbd`，取自 chenfeng 原厂 FDT）已 pin 进目标仓库；`WaLymT/UniXNU-sm8635-common` 仍是 GPU/GMU 参考 |
| **DT 覆盖度** | ⚠️ 仅 CPU0 | `dts/chenfeng27.dts` 只启用 CPU0 并导出 intc/timer；UFS/GPU/GMU/显示/SMMU 未接 |
| **payload / userdata** | ❌ 未做 | 只跑 `steps=kernel`；需要 `[payload]`、根策略、`UNIXNU_UNIQUE_CHIP_ID` |'''
if old_risk in t:
    t = t.replace(old_risk, new_risk, 1)
    print('AI-HANDOFF: risk table updated')

old_next = '''1. **SM8635 共享支持已存在并已接入**：`WaLymT/UniXNU-sm8635-common` @ `e5e55fc0…`
   （`soc.toml`、`configs/sm8635.config`、`dts/sm8635.dtsi`、`kits/Sm8635Platform`、空补丁序列）。
   目标仓库 `AodingGHS/UniXNU-chenfeng27` 已 pin 该 feed，`unixnu defconfig` 本地通过。
   下一步是跑 CI 拿**真实 SM8635** 的首个错误，并按其 dtsi 补充本板 DT（分区、引脚、电源、SMMU 流）。'''
new_next = '''1. **内核链路已通**（run `49113161355`）。下一步按依赖补齐 DT 与驱动：先 UFS（`ufshc` 段已有，
   需 iommus/时钟/电源），再显示（GOP 走 UEFI），GPU/GMU 最后；每接一个就在 CI 上跑一次 `steps=kernel`。
   参考 `WaLymT/UniXNU-peridot` 的同 SoC 驱动接入顺序。'''
if old_next in t:
    t = t.replace(old_next, new_next, 1)
    print('AI-HANDOFF: next step 1 updated')

h.write_text(t, encoding='utf-8')
PY
grep -c '^## 169' "$W/STATUS.md"
echo "STATUS_169_DONE"
