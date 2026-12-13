#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-167.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib

# ---------- STATUS §167 ----------
status = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = status.read_text(encoding='utf-8')
add = '''
## 167. 纠正：SM8635 共享支持存在，目标仓库已接上真实 SoC（2026-12-13 20:50）

### 纠正此前的错误结论

此前记录"上游 `UniXNU-sm8635-common` 为 404"——**只查了 `UniXNU/` 组织**。
实际该仓库在作者个人账号下：

- **`WaLymT/UniXNU-sm8635-common`**（"Shared Qualcomm SM8635 (cliffs) support for UniXNU device ports"）
- 提交 `e5e55fc06ba1e4c03fef51c96b997b5a587053f8`（2026-11-17）
- 内容：`soc.toml`（components: ArmCpu, ArmDTPlatform）、`configs/sm8635.config`、
  `dts/sm8635.dtsi`（CPU/GIC/UFS/GPU/GMU/SMMU 节点，默认 disabled）、`kits/Sm8635Platform`、
  `patches/xnu/series`（空）、GMU 预处理脚本
- 配套设备仓库 **`WaLymT/UniXNU-peridot`**（Redmi Turbo 3 / POCO F6，同 SM8635，iPadOS 17.7.11 arm64）

### 目标仓库已接入

`device-repos/UniXNU-chenfeng27`（= `AodingGHS/UniXNU-chenfeng27`）改动：

| 改动 | 内容 |
|---|---|
| `feeds.toml` | pin `WaLymT/UniXNU-sm8635-common` @ `e5e55fc…` |
| `board.toml` `config_fragments` | 加 `soc:configs/sm8635.config` |
| `board.toml` `patch_series` | SoC 段改为 `soc:patches/xnu/series`（sm8635 的布局，不再是 sm8550 的 `xnu-12377`）|
| `dts/chenfeng27.dts` | `/include/ "sm8635.dtsi"`，并声明 model/compatible/memory |

本地验证：`unixnu defconfig chenfeng27_defconfig` 成功，`unixnu status` 显示

```
arch  : profiles/arch/arm64e
soc   : UniXNU-sm8635-common
os    : profiles/os/ipados-27.0.1-24A446
device: device-repos/UniXNU-chenfeng27
components: ArmDTPlatform, ArmCpu, XnuPrelink
```

### 正在跑

run **`49111005452`**（`device_repository=AodingGHS/UniXNU-chenfeng27`、`steps=kernel`、`xcode=26.6`），
目标是拿到**真实 SM8635** 配置下的首个错误。

### 仍未做

- `dts` 里只声明了 CPU/GIC 等来自 SoC 的共享节点与 memory，尚未按本板 DT 填充分区、引脚、电源等；
- 本板仍缺 `[payload]`、根策略、`UNIXNU_UNIQUE_CHIP_ID`（payload 阶段才需要）；
- 真机未动。
'''
if '## 167.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 167 appended')
else:
    print('STATUS 167 already present')

# ---------- AI-HANDOFF.md correction ----------
h = pathlib.Path('/mnt/e/新建文件夹 (2)/AI-HANDOFF.md')
t = h.read_text(encoding='utf-8')
old_row = "| **SM8635 平台源** | ❌ 缺失 | 上游 `UniXNU-sm8635-common` 为 404；目标仓库只能在 `fetch` 阶段停 |"
new_row = ("| **SM8635 平台源** | ✅ 已找到并接入 | **`WaLymT/UniXNU-sm8635-common`** @ `e5e55fc0…`（不在 UniXNU 组织下；"
           "配套设备仓库 `WaLymT/UniXNU-peridot`）。目标仓库已 pin 该 feed，本地 `defconfig` 通过 |")
if old_row in t:
    t = t.replace(old_row, new_row, 1)
    print('AI-HANDOFF.md: SM8635 row corrected')
else:
    print('AI-HANDOFF.md: row text not found')

old_step = """1. **建立 `UniXNU-sm8635-common`**：`soc.toml`、`patches/xnu-12377/series`、`dtsi`、平台驱动。
   参考 `~/UniXNU/out/feeds/UniXNU-sm8550-common-*/`（同样结构）与 `docs/porting/soc-support.md`。
   完成后把目标仓库 `feeds.toml` 的 pin 打开，跑同一套 CI，即可看到**真实 SM8635** 的首个错误。"""
new_step = """1. **SM8635 共享支持已存在并已接入**：`WaLymT/UniXNU-sm8635-common` @ `e5e55fc0…`
   （`soc.toml`、`configs/sm8635.config`、`dts/sm8635.dtsi`、`kits/Sm8635Platform`、空补丁序列）。
   目标仓库 `AodingGHS/UniXNU-chenfeng27` 已 pin 该 feed，`unixnu defconfig` 本地通过。
   下一步是跑 CI 拿**真实 SM8635** 的首个错误，并按其 dtsi 补充本板 DT（分区、引脚、电源、SMMU 流）。"""
if old_step in t:
    t = t.replace(old_step, new_step, 1)
    print('AI-HANDOFF.md: next-step text updated')
else:
    print('AI-HANDOFF.md: next-step text not found')
h.write_text(t, encoding='utf-8')
PY
grep -c '^## 167' "$W/STATUS.md"
grep -c 'WaLymT/UniXNU-sm8635-common' "$W/AI-HANDOFF.md"
echo "STATUS_167_DONE"
