#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-109.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
## 109. UFS 真机调试进度（2026-12-11 09:25）：卡在首条命令的 DMA

### 109.1 已确认的里程碑（真机实测）

| 里程碑 | 证据 |
|---|---|
| 驱动匹配/实例化 | `NATIVE_UFS inspect`、`NATIVE_UFS trace N` 都能打印 |
| 控制器可访问 | `gdsc=f822f800`、各时钟分支=1、`cap=d5c7031f`、`ver=000400` |
| 类名冲突修复 | 改注册为 `UniXNUBlockStorageDevice` 后不再重复类 panic |
| DMA 分配 | 大块物理连续分配会阻塞；`native-ufs-dma=1`（单槽）成功 |
| SMMU 接管 | stream 0x60 已有映射→接管条目→接管其 CB（关 SCTLR、改 bypass），`configureUfsSmmu` 的读回校验全过 |
| 请求队列 | `hostStopQueue` ✓、`hostStartQueue` ✓（`trace 10` 出现）|
| 发命令前状态 | `is=0`、`hcs=0x10f`（各 ready 位齐）、`db=0`、`hce=1`、`UTRLBA=0x8cbeca000` |

### 109.2 当前卡点

`hostNop()`（第一条 UFS 命令）内部不返回：
- `trace 10`（队列启动后）能到，`nop 1`（进入 hostNop）能到；
- `nop 3`（`hostSubmit` 返回后）**到不了**；
- `pollUfsTransfer` 每轮都查 `expired()`，200 ms 超时形同虚设 ⇒ 卡在轮询里的 **MMIO 读**（`doorbell()`/`interrupt()`）——即命令触发的 DMA 把控制器/总线挂住了。

**最可能的根因**：命令发起后控制器对 `0x8cbeca000`（4 GiB 之上）做 DMA，链路/SMMU 未真正放行，控制器停在总线上，后续 MMIO 读不返回。

### 109.3 下一步候选（按代价排序）

1. 让 DMA 缓冲落在 **4 GiB 以下**（或在控制器可 DMA 的低地址区），绕开 64 位/SMMU 路径；
2. 命令前补 **UIC DME_LINKSTARTUP / 电源模式**（设备可能处于 UFS-PowerDown，ABL 虽把控制器留在 UP，但 dev 侧未唤醒）；
3. 用 `probe=9`（沿用固件请求列表 + 固件区的 UTRD）再验证一次——若同样卡死，则确认与缓冲地址无关，而是链路/设备侧未就绪。

### 109.4 工具沉淀（本机已有）

- `hostTrace(step, name)` + `native-ufs-trace=N`：定点 panic 打印；
- `native-ufs-dma=<n>`：DMA 布局起始尺寸；
- `native-ufs-nopstep=<1|2|3>`：`hostNop` 内部断点（含控制器寄存器快照）；
- `native-ufs-smmu-late=1`：把 SMMU 编程挪到队列启动之后；
- 构建脚本：`scripts/ufs-*.sh`（kbuild + payload + vendor_boot 一条龙）。
"""
text = status.read_text(encoding='utf-8')
if '## 109. UFS 真机调试进度' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 109')
else:
    print('already present')
PY
echo "STATUS_109_DONE"
