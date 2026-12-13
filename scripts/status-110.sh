#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-110.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
## 110. UFS 链路已确认 UP；卡点在「首条 UTP 命令不完成」（2026-12-11 09:47）

### 110.1 本轮新增的真机事实

用 `hostUic()`（UIC 命令通道）做了两步查询：

| 查询 | 结果 | 含义 |
|---|---|---|
| `DME_GET PA_PWRMODE`（attr 0x1560）| `0x00000002`（前后一致）| **链路已在 PWM G2 模式**，设备供电/链路 UP |
| `DME_LINK_STARTUP`（UIC opcode 0x07）| `code=0xa`（拒绝）| 链路已启动，重复启动被拒——**不需要再启动** |
| `HCS`（0x30）| `0x0000010f` | UTRLRDY/UTMRLRDY/UCRDY/UPMRDY + **bit8 UP** 全置位 |
| `IS`（0x20）/ `HCE`（0x34）/ `DB`（0x58）| `0` / `1` / `0` | 无残留状态、控制器使能、门铃空闲 |

⇒ UIC（无 DMA 的命令通道）**完全可用**；UTP（带 DMA 的传输通道）在第一条 `NOP OUT` 上不返回。

### 110.2 为什么判断是 UTP/DMA 而非链路

- UIC 命令走寄存器，不碰 DMA → 工作正常；
- UTP 命令要控制器去读我们的 UTRD/UCD（物理地址 `0x8cbeca000`，4 GiB 之上）→ 一提交就卡；
- `pollUfsTransfer()` 每轮都检查 200 ms 超时却永不返回 ⇒ 卡在循环里的 **MMIO 读**（`doorbell()`/`interrupt()`）被总线挂住，典型的 DMA/总线卡死。

### 110.3 下一步的三个候选（按可能性排序，每个都有明确验证点）

1. **控制器到不了 4 GiB 以上的 DMA 缓冲**
   - 验证：把缓冲压到 4 GiB 以下再发同一条命令。
   - 实现：`hostBringUp` 里 `wide` 由 `CAP[16]` 决定；当前 `CAP=0xd5c7031f` → bit16=1。加启动参数 `native-ufs-low-dma=1`，强制 `wide=false` 走「phys+bytes ≤ 4 GiB」分支重试分配。

2. **设备未完成 fDeviceInit（需先做 query 初始化）**
   - 验证：`hostQueryRead(0x03, 0x01, &flag)` 读 `fDeviceInit`（0x01）；非 0 则先 `SET FLAG` 再轮询。
   - 现状：驱动注释记载 sheng 板上 `fDeviceInit = 0`（厂商 OS 已初始化），**我们的设备没有这一步**。

3. **UTRDB 提交顺序/寄存器**
   - 验证：提交前 `IS=0`；提交后立刻读 `IS`，若 `IS` 的 UTRCS(bit0) 永不置位则控制器没处理该请求。
   - 现有工具：`native-ufs-nopstep=3` 会在 `hostSubmit` 返回后打印 `result/ocs/is/db`——但当前连返回都没有，说明卡在轮询内部。

### 110.4 已加入的调试设施（下次直接用）

| 启动参数 | 作用 |
|---|---|
| `native-ufs-trace=N` | 在第 N 个 `hostTrace` 点 panic（0/1/2/3/4/5/20/21/22/23/8/9/10/11/12/13/14）|
| `native-ufs-dma=1` | DMA 从单槽布局开始尝试（绕开大块连续分配阻塞）|
| `native-ufs-nopstep=1|2|3` | `hostNop` 内断点，含 `is/hcs/db/hce/ba` 快照 |
| `native-ufs-linkup=1|2` | 链路启动（=1 报告后停，=2 继续到 NOP 并汇总）|
| `native-ufs-smmu-late=1` | SMMU 编程挪到队列启动之后 |
| `hostUic(cmd,arg1..3,&code,&value)` | 通用 UIC 通道（已实现，`DME_GET`/`DME_LINK_STARTUP` 均验证可用）|
"""
text = status.read_text(encoding='utf-8')
if '## 110. UFS 链路已确认 UP' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 110')
else:
    print('already present')
PY
echo "STATUS_110_DONE"
