#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-106.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
## 106. probe=10 卡在彩条 → 用编号 trace 定位 hostBringUp 内部（2026-12-11 07:02）

### 106.1 现象与判断

`native-ufs-probe=10` 真机：**卡在彩条，无 panic**。probe=2 已证明控制器寄存器可读，所以卡点在
`hostBringUp()` 内部——它接下来要做：DMA 分配 → `hostStopQueue()` → `smmuBypassStream(0x60, …)` → 建队列/发命令。
源码注释里明确提过 SMMU 的流寄存器组读起来可能"never returned"，是首要嫌疑。

### 106.2 加编号 trace

在驱动里加 `hostTrace(step, name)`（由 `native-ufs-trace=N` 触发 panic），埋在：

| step | 位置 |
|---|---|
| 2 | `hostStopQueue()` 之前 |
| 3 | `hostStopQueue()` 之后 |
| 4 | `smmuBypassStream()` 之前 |
| 5 | `smmuBypassStream()` 之后 |

内核 `429d2c8da399fb5a…`，四张镜像（都是 `cpus=1 native-ufs-probe=10 native-ufs-trace=N`）：

| 文件 | sha256（前 24）|
|---|---|
| `out/vendor_boot-chenfeng-ipad-ufstrace2.img` | `be6ca9a3b9d59fa00191020c` |
| `out/vendor_boot-chenfeng-ipad-ufstrace3.img` | `3bb81a4786d60443a9951e34` |
| `out/vendor_boot-chenfeng-ipad-ufstrace4.img` | `1abcb10b706ecb56322d0251` |
| `out/vendor_boot-chenfeng-ipad-ufstrace5.img` | `42d432f6261c7807ce6ffea8` |

### 106.3 二分步骤

1. 刷 `trace2`：panic → 走到 `hostStopQueue` 之前；不 panic（仍彩条）→ 卡在更早（DMA 分配/映射）。
2. 若 1 有 panic，刷 `trace4`：panic → 走到 SMMU 之前；不 panic → 卡在 `hostStopQueue`。
3. 若 2 有 panic，刷 `trace5`：panic → SMMU 调用也过了；不 panic → **卡在 `smmuBypassStream`（SMMU 流 0x60）**。
"""
text = status.read_text(encoding='utf-8')
if '## 106. probe=10 卡在彩条' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 106')
else:
    print('already present')
PY
echo "STATUS_106_DONE"
