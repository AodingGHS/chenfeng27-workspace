#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-141.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 141. 新假设：轮询循环的退出依赖定时器，而定时器在 cpus=1 下不走（2026-12-12 18:42）

真机序列（今天下午）：

| 时间 | 镜像 | 结果 |
|---|---|---|
| 18:24 | `vb-ring2`（写门铃 + 读一次门铃，无 dsb）| **`db=1`，正常返回** |
| 18:27 | `vb-ring4`（写 + 20×(IODelay 1ms + 读门铃)）| 彩条（按你 18:29 的回报）|
| 18:33 | `vb-nois`（不读 IS + 完整路径）| 彩条 |
| 18:37 | `vb-noispanic`（不读 IS + 失败即 panic）| 彩条 |

**关键推理**：`vb-noispanic` 仍然彩条，说明不是"静默失败"而是**真挂死**；而 `nois` 已经排除了 IS 读。
剩下的唯一时间依赖点是 `pollUfsTransfer` 的退出条件：

```cpp
if (port.expired()) return UfsTransferEnd::Timeout;   // mach_absolute_time() >= deadline
```

本项目此前就有两条独立证据指向"`cpus=1` 下定时器不前进"：`IOSleep(2000)` 不返回、看门狗线程从不触发。
**若时间不走，这个循环永不退出** → 彩条、无 panic、无超时，与全部现象吻合。

### 两个决定性镜像

| 镜像 | 内容 | 判读 |
|---|---|---|
| `C:\\cf\\vb-timer.img` = `0ca7603cb1019e25…` | `native-ufs-timer=1`：`IODelay(10ms)` 前后读 `mach_absolute_time()` | `d1=d2=0` ⇒ 假设成立；正常值 ⇒ 否定 |
| `C:\\cf\\vb-pollcap.img` = `c7c66e229bbc8d10…` | `nois=1 pollcap=4000 panic=1`：**按迭代次数**退出 | 出现 `NOP OUT` ⇒ 有界失败；仍彩条 ⇒ 另有卡点 |

（内核 `594a68dec9f70d22…`，含 `native-ufs-timer` 与 `native-ufs-pollcap`；
`TransferPoll.h` 增加 `gPollLimit` 硬上界，不再只依赖 deadline。）

### 若假设成立

把驱动里所有以 `mach_absolute_time()` 为主的超时改成"迭代次数上界"（`native-ufs-pollcap` 已实现），
即可让 UTP 路径变成有界推进，而不需要定时器工作。
"""
if '## 141.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 141 appended')
else:
    print('STATUS 141 already present')
PY
grep -c '## 141' "$W/STATUS.md"
echo "STATUS_141_DONE"
