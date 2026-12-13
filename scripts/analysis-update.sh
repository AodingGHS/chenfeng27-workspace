#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/analysis-update.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
a = w / 'ANALYSIS.md'
text = a.read_text(encoding='utf-8')
add = """
## 8. 已实现的两项改动（编译通过：内核 `f1daac7d…`）

### 8.1 `native-ufs-wait=3`：只轮询、永不睡眠

`CompletionWait.h` 增加 `kUfsWaitPoll = 3`，`ufsWaitStep()` 首行判定：

```cpp
if (mode == kUfsWaitPoll) return UfsWaitStep::Pause;   // IODelay(2)，不 thread_block
```

用于排除 §3 所述的"`cpus=1` 下 `thread_block` 不可靠"干扰：命令要么完成，要么**有界超时**后
`bring-up failed: NOP OUT`，不会再静默挂住。

### 8.2 `native-ufs-uic=1|2`：用 UIC 唤醒/校验（不经 UTP）

新增 `hostDme(opcode, attr, selector, setValue, &value)`：

- `=1`：`DME_SET PA_PWRMODE=0x11`（尝试把链路带到 fast 模式唤醒器件）
- `=2`：`DME_SET PA_PWRMODE=0x10`，随后读 `PA_TXGEAR(0x1563)`、`PA_RXGEAR(0x1564)`、`PA_PWRMODE(0x1560)`

无论哪种，最后 panic 打印：

```
NATIVE_UFS uic: setcode=… txgear=…/… rxgear=…/… pwr=…/… hc is=… hcs=…
```

**判读**：

| 现象 | 含义 |
|---|---|
| `setcode=0` 且 `txgear/rxgear` 值合理（如 1..4）| 属性 ID 正确、DME_SET 生效 → 器件已被唤醒，再跑 E1 |
| `setcode` 非 0（1=MIB 无效、2=值不支持…）| 属性 ID 或取值不对 → 换 ID/取值重试 |
| `txgear=0` | 链路未训练/未激活 → 需要 link startup（但之前返回 0xa，说明已启动）|

## 9. 修订后的实验顺序（每步一次刷机）

1. `native-ufs-uic=2` → 校验属性 ID 与链路齿轮（**先证读通道可信**）
2. `native-ufs-uic=1` → 尝试唤醒
3. `native-ufs-root=1 native-ufs-dma=1 native-ufs-wait=3` → 纯轮询下跑首条命令：
   - 出现 `bring-up failed: NOP OUT` ⇒ MMIO 读没挂，只是命令没完成（器件问题）
   - 仍彩条 ⇒ 提交后 MMIO 读确实挂死（控制器侧）
"""
if '## 8. 已实现的两项改动' not in text:
    a.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('ANALYSIS.md extended')
else:
    print('already present')

status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add2 = """
## 120. 代码分析定论与新开关（2026-12-11 20:26）

- 分析文档：[ANALYSIS.md](ANALYSIS.md)
- 结论：驱动逻辑无卡死 bug；卡点在「UTP 提交后控制器 MMIO 读不返回」，而 Linux 用来唤醒器件的
  `START STOP UNIT` 恰好走 UTP → 死锁。唯一可打破死锁的通道是 **UIC DME_SET**（不经 UTP）。
- 新增：`native-ufs-wait=3`（只轮询、永不睡眠，排除 `cpus=1` 下 `thread_block` 干扰）、
  `native-ufs-uic=1|2`（DME_SET PA_PWRMODE / 属性交叉校验）。
- 编译验证：内核 `f1daac7dfe3c6def…`（pass1/pass2 rc=0）。
"""
if '## 120. 代码分析定论' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add2, encoding='utf-8')
    print('STATUS section 120 appended')
else:
    print('STATUS already has 120')
PY
echo "ANALYSIS_UPDATE_DONE"
