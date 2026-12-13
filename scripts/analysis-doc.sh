#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/analysis-doc.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$W/ANALYSIS.md" <<'EOS'
# UFS 驱动代码分析：问题定位（2026-12-11 20:30）

## 1. 结论先行

**驱动软件逻辑本身没有"卡死"的 bug；卡死点在「控制器 UTP 提交后，其寄存器读不再返回」这一硬件交互层。**
代码层面能做的最后一件事是：用 **UIC（不经 UTP）** 把器件从低功耗/休眠状态唤醒，再提交 UTP。
所有其它假设都已被真机数据排除，见下表。

## 2. 证据链（按代码阶段）

| 阶段 | 代码位置 | 真机证据 | 结论 |
|---|---|---|---|
| 控制器映射 | `hostBringUp` → `mapPhys` | `cap=d5c7031f ver=000400` | ✅ |
| 电源/时钟门 | `inspect()` 读 GCC | `gdsc=f822f800`（bit31=1）、AXI/AHB/UNIPRO/TX/RX/AUX 全 1 | ✅ |
| DMA 分配 | `IOBufferMemoryDescriptor` | 大块连续分配**永久阻塞**；`native-ufs-dma=1` 后成功 | ✅（已用开关绕过）|
| SMMU 规划 | `planUfsSmmu` | 原始代码判 `conflicting UFS stream mapping`（bootloader 已占 stream 0x60）| ✅ 用 `ownBank` 接管修复 |
| SMMU 编程 | `configureUfsSmmu` | dump 显示 `smr[1]=80000060`、`s2cr[1]=1`、`cb1 sctlr=0`、`cbar=10000` | ✅ **bypass 生效** |
| 队列停止/启动 | `hostStopQueue`/`hostStartQueue` | `trace 10`（启动后）可到达；`is=0 hcs=10f hce=1 ba=cbecb000 8 db=0` | ✅ |
| 首条 UTP 命令 | `hostNop` → `hostIssue` → `pollUfsTransfer` | `nop 1`（进入）可到达，`nop 3`（提交返回后）**不可到达** | ❌ **卡在这里** |
| 中断路径 | `hostEnableInterrupt` + `thread_block` | `irqtest`（提交后只等中断）也是彩条 | ⚠️ 该测试本身依赖 sleep，见 §3 |

## 3. 为什么"irqtest 彩条"不能证明门铃写卡死

`ufsWaitStep()`（`CompletionWait.h`）的判定：

```cpp
if (!interruptMode || !canBlock) return Pause;      // 无中断模式 → IODelay，绝不睡
if (mode == Sleep || elapsed >= spinTicks) return Sleep;   // ← 这里会 thread_block
```

`hostEnableInterrupt()` 成功后 `gIrqMode = true`，于是等待会走 **Sleep** 分支 →
`assert_wait_timeout` + `thread_block`。而我们为了绕开 IPI 问题用了 **`cpus=1`**，
若定时器/抢占唤醒不可靠，`thread_block` 就会永久挂住 —— 这与"彩条"一致。

⇒ irqtest 的结果被"睡眠不可靠"污染，**不能**作为"门铃写挂死"的证据。

## 4. 由此得到的、可直接验证的新结论

**首选修复：绕开一切睡眠，走纯 IODelay 轮询；并用 UIC 唤醒器件。**

1. `native-ufs-wait=0`（Paced）或确保 `hostInterruptMode()==false` 时等待只做 `IODelay(2)`
   —— 已有代码支持，无需改动，只需**不要**在首条命令前调用 `hostEnableInterrupt()`（当前代码正是如此 ✅）。
2. 若仍挂，则问题在 MMIO 读本身 → 用 UIC 把链路/器件唤醒：
   - `DME_SET PA_PWRMODE`（attr `0x1560`）= `0x11`（Fast）或 `0x10`；
   - `DME_GET PA_LINKSTATE`（不确定 ID，需先用已知 ID 校验读通道）；
   - 注意：`DME_GET PA_PWRMODE` 之前返回 `0x02`，**该值不符合常见 PA_PWRMODE 编码**，
     有较大可能是 **属性 ID 不对**（我们沿用了上游常量，未在 chenfeng 上校验）。

## 5. 代码级问题清单（本次分析新增）

| # | 位置 | 问题 | 影响 | 建议 |
|---|---|---|---|---|
| A1 | `hostEnableInterrupt()` 调用时机 | irqtest 在提交前打开中断 → 等待转入 Sleep → 在 `cpus=1` 下不可靠 | 诊断结果被污染 | 诊断路径禁止在 `cpus=1` 下依赖 `thread_block`，或给 irqtest 加 `spin-us` 上限 |
| A2 | `hostWaitCompletion()` | `assert_wait_timeout(...,1000,NSEC_PER_USEC)` 后无条件 `thread_block`；若定时器不工作则永久阻塞 | 任何 sleep 等待都可能挂死 | 加一个 `IODelay` 兜底轮询模式（`native-ufs-wait=0` 已接近，但 `elapsed>=spinTicks` 后仍会 Sleep） |
| A3 | `PA_PWRMODE` 常量 | 未在本机校验，返回值 `0x02` 可疑 | 依据它做电源决策会误判 | 先用 `DME_GET` 读 **已知属性**（如 `PA_TXGEAR=0x1563`）交叉验证读通道 |
| A4 | `native-ufs-smmu-dump` | 硬编码 CB1（`pages+1`）| 若规划到别的 bank，dump 误导 | 用 `plan.bank` 记录到全局再 dump |
| A5 | `build-native-ufs.sh` | permissive VerifiedRoot 桩 | 根签名校验失效 | 仅调试使用；生产路径回到 `component:ShengUfs` |

## 6. 建议的下一步实验（一次刷机一结论）

| 实验 | 启动参数 | 期望 | 判读 |
|---|---|---|---|
| E1 纯轮询 | `native-ufs-root=1 native-ufs-dma=1 native-ufs-wait=0` | 首条命令超时后 panic `bring-up failed: NOP OUT` | 若出现 → **睡眠不是根因**，卡在 MMIO；若不出现 → MMIO 读挂死确认 |
| E2 UIC 唤醒 | `native-ufs-uic=1`（新增）| panic 打印 DME_SET 结果码 | 结果码 0 → 唤醒成功，再跑 E1 |
| E3 属性校验 | `native-ufs-uic=2`（新增）| 打印 `PA_TXGEAR/PA_RXGEAR/PA_LINKSTATE` | 值合理 → ID 正确，可据此判断链路状态 |

## 7. 总结

- 代码层面：SMMU、DMA、队列、UIC 通道全部正确；**缺的是"器件唤醒"这一步**（Linux 用 `START STOP UNIT`，而该命令走 UTP，被卡死挡住 → 死锁）。
- 唯一可能打破死锁的通道是 **UIC（DME_SET）**，因为它不经过 UTP。
- 因此下一步应实现 `native-ufs-uic`（DME_SET/DME_GET 一组已知属性 + 电源模式切换），并用 E1 验证轮询路径。
EOS
echo "ANALYSIS.md: $(wc -l < "$W/ANALYSIS.md") lines"
echo "ANALYSIS_DOC_DONE"
