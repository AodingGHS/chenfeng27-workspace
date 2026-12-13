# 代码复查与内部审计（2026-12-11 19:10）

## 0. 方法

- **上游**：`github.com/UniXNU/ShengUfs` @ `8f7ea0f20edef952a62233275c2e1ac659f281e2`（`components.toml` pin 的版本，与远端 HEAD 一致）
- **本地**：`~/chenfeng-local/drivers/NativeUfs`（构建时复制进 tree）
- **比较**：`diff -u` 全量对比，逐段分类；复查后再次对比

## 1. 偏差清单

### A. 适配本机必需（建议上游化）

| # | 位置 | 内容 |
|---|---|---|
| A1 | `NativeUfs.cpp:147,151` | compatible 同时接受 `qcom,ufshc`（真机 DT 用通用名）|
| A2 | `NativeUfs.cpp` provider 判断 | 同时接受 `IOPlatformDevice`（ADT 的 `arm-io/ufshc` 是这种）|

### B. 本平台启动阶段约束（有条件上游化）

| # | 内容 | 原因 |
|---|---|---|
| B1 | `native-ufs-dma=<n>` 从更小布局起分配 | 早期启动 `vm_pageout` 未运行，大块物理连续分配会永久阻塞 |
| B2 | `SmmuTakeover.h` 的 `ownBank` 接管 | bootloader 已把流 0x60 映射到 CB1（translation），原逻辑判为 `conflicting UFS stream mapping` 拒绝启动 |

### C. 诊断脚手架（默认关闭）

| # | 开关 | 作用 |
|---|---|---|
| C1 | `native-ufs-smmu-skip=1` | 完全不编程 SMMU，沿用固件状态（隔离用）|
| C2 | `native-ufs-smmu-dump=1` | 提交前转储 SMR/S2CR/CB1/控制器寄存器 |
| C3 | `native-ufs-irqtest=1` | 提交后只等中断、不做任何 MMIO 读（区分"门铃写挂"与"状态读挂"）|

### D. 本次复查修复的 bug

| # | 位置 | 问题 | 修法 |
|---|---|---|---|
| D1 | `gRootDiagnostic.fsrBefore` | `read32(gHost.cb, 0x58)` 未守卫 → `smmu-skip` 时空指针 | 加 `gHost.cb ?` |
| D2 | `gRootDiagnostic.cba2r` | `read32(gHost.smmu, …)` 未守卫 | 加 `gHost.smmu ?` |
| D3 | `hostReachable` | 已有 `if (!gHost.smmu) return false;` 后又写 `gHost.smmu ? … : 0` 死代码 | 去掉三元 |
| D4 | `hostBringUp` | `gHost.smmuMap->getVirtualAddress()` 未守卫 → 曾产生 data abort（pc `hostBringUp+0x5b8`）| `gHost.smmuMap ? … : 0` |
| D5 | 状态转储 | `read32(gHost.smmu + off)` 与 `read32(base, off)` 签名不符（编译失败）| 改为 `read32(gHost.smmu, off)` |

### E. 复核确认无问题的点

- `NativeUfs.cpp:945-965` 诊断块已用 `if (gHost.smmu && gHost.cb)` 守卫 ✓
- `hostReachable` 的 `!wide` 4 GiB 判定 ✓
- `SmmuTakeover.h` 的 `ownBank` 路径读回校验（SCTLR/CBAR/S2CR）在真机验证通过 ✓

## 2. 复查后再次对照

| 文件 | 差异规模 |
|---|---|
| `NativeUfs.cpp` | 102 行（A1/A2 + B1 + C1–C3 + D1–D5）|
| `SmmuTakeover.h` | 接管段（`ownBank` 字段、匹配分支、状态检查放宽、配置写入）|

其余文件（`GccUfs.h`、`RootQueue.h`、`RootCommands.h`、`CompletionWait.h` 等）与上游**完全一致**。

## 3. 内部审计

### 3.1 构建脚本 `scripts/build-native-ufs.sh`

- **作用**：把 `NativeUfs` + `IOBlockStorageDevice`（注册名改为 `UniXNUBlockStorageDevice`）+ permissive VerifiedRoot 桩打进 `build/sheng-ufs/libShengUfs.a`。
- **风险**：permissive 桩让根签名校验失效（`vr_*` 恒返回 `VR_OK`），**只允许用于首次启动调试**；文件内有注释说明。
- **已修**：剥离 `-Werror`（否则 `doSynchronizeCache` 弃用告警会把编译变成失败）。
- **已知限制**：只有 `IOBlockStorageDevice.cpp` 被重写注册名；若上游再引入其他同名类需同步处理。

### 3.2 `board.toml` 变更

| 项 | 现状 | 建议 |
|---|---|---|
| `[kernel] archives` | 用本地 `build-native-ufs.sh` | 改回项目标准 `component:ShengUfs` + `build-sheng-source-storage.py` |
| `[userdata]` | 已加几何（`first_lba/last_lba/lba_bytes`）与 `windows` | 保留（符合项目文档要求）|
| kernel_args | 构建脚本临时注入 `cpus=1 pmgr=2 native-ufs-*` | 长期应固化到 defconfig/构建器 |

### 3.3 脚本卫生

- `scripts/` 下已有 100+ 个一次性实验脚本，命名与职责重叠
- 建议：归档到 `scripts/archive/`，保留 `ufs-*`（驱动补丁）、`*build*.sh`（镜像）、`status-*`（记录）三类

## 4. 结论

1. 驱动层与上游的偏差**已全部有据可查**，其中 A1/A2 属于本机适配、B1/B2 属于平台约束、C 类为诊断、D 类为本轮修复的 bug。
2. 复查后无遗留的空指针/签名类问题；`smmu-skip` 与 `irqtest` 两条诊断路径均已可安全运行。
3. 首次启动所需的 `userdata-root.img`（8.74 GiB）已生成并通过哈希对照；剩余阻塞在**控制器 UTP 提交**（真机现象：写门铃后 MMIO 不再返回），需要 PHY/电源序列或中断路径的进一步证据。

## 5. 第二轮修复（复查后的功能性 bug）

| # | 位置 | 问题 | 修法 |
|---|---|---|---|
| F1 | `hostReachable()` | `if (!gHost.smmu) return false;` 使 `native-ufs-smmu-skip=1` 时**所有** DMA 都被判为不可达（`hostContiguous`/`hostSlotsUpgrade` 必失败），与"跳过 SMMU、沿用固件映射"的语义矛盾 | 新增 `gSmmuSkipped`：跳过后 `hostReachable` 返回 true；开关在 `hostBringUp` 最前面解析，DMA 分配阶段即可见 |
| F2 | `native-ufs-irqtest` | 用裸偏移 `kUcdOffset` 手工拼 UTRD，与驱动实际的槽位几何（`hostSlotGeometryRegionA`）可能不一致 | 改用 `ufsSlot(0)` 的 `utrd/ucd/ucdPhys`，与生产路径同源 |

编译验证：内核 `bc1de5ec06af1d20…`（pass1/pass2 均 rc=0）。

## 6. 最终对照与补丁

- 补丁序列（本地仓库 `~/chenfeng-local/review-ufs`）：
  - `b47768e` upstream：`UniXNU/ShengUfs 8f7ea0f2…`（35 个文件，原样）
  - `2dbcbb3` chenfeng：适配 + 诊断 + 全部修复
- 可复查补丁文件：**[chenfeng-ufs.patch](chenfeng-ufs.patch)**（246 行）
- 最终 diffstat：

```
 NativeUfs.cpp  | 103 +++++++++++++++++++++++++++++++++++++++++++++++++--------
 SmmuTakeover.h |  21 ++++++++----
 2 files changed, 105 insertions(+), 19 deletions(-)
```

其余 33 个文件与上游逐字节一致。
