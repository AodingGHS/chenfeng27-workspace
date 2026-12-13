#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-112.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
## 112. 问题分析汇总与「明早两次刷机」方案（2026-12-11 11:17）

### 112.1 因果链（所有真机事实）

```
UIC 通道（纯寄存器）          → 正常（PA_PWRMODE=0x02、LINK_STARTUP=0xa）
控制器提交前状态              → 正常（IS=0, HCS=0x10f, HCE=1, DB=0, UTRL 运行）
ABL 最后一条命令              → OCS=0，正常完成（dump 证明硬件能干活）
我们提交任何 UTP 请求         → 之后对控制器的 MMIO 读不再返回（超时机制失效）
```

已排除：DMA 缓冲地址（低地址/固件区都试过）、队列状态（不动队列也试过）、
UTR D 格式（照抄固件格式也试过）、数据 DMA（无数据 QUERY 也试过）。

⇒ 两种可能，必须用「提交后完全不读 MMIO」来区分：
**A. 门铃写（`0x58`）本身把总线挂住**；**B. 提交是好的，但之后读 `IS/DB` 挂住**。

### 112.2 明早只需刷两次

| 镜像 | sha256 | 做什么 | 判读 |
|---|---|---|---|
| `out/vendor_boot-chenfeng-ipad-ufsfwfmt2.img` | `fd0d65a19ea4caf8…` | 提交后只 `IOSleep(2000)`，**完全不读控制器 MMIO**，然后 panic | ① 出现 `fwfmt 2: submitted, slept…` ⇒ **写门铃没问题，是「读」挂住**（方案 B）→ 之后全部改成「内存 OCS 轮询 + 中断」，彻底绕开控制器读；② 彩条 ⇒ **门铃写就把总线挂住**（方案 A）→ 需要先复位 UTRL/控制器或走中断路径 |
| `out/vendor_boot-chenfeng-ipad-ufsfwfmt3.img` | `97c8122243e4fe32…` | 提交后**只读内存里的 UTRD.OCS 字段**（不发任何控制器 MMIO 读）| 打印 `ocs=`：若变成 0 ⇒ 命令其实完成了、只是控制器寄存器读不通（**最理想**：直接改成内存轮询即可）；若仍是 0xf ⇒ 命令真的没执行 |

内核：`f2e455d8399fcb0d…`（含 `hostUic`、链路查询、fwfmt 2/3、看门狗、trace、nopstep、nostop、low-dma 等全部诊断）。

### 112.3 若确认是「读挂住」（方案 B），后续改动已想好

1. `hostAwait`/`pollUfsTransfer` 改为**只轮询内存描述符的 OCS**（`utrd[8]`），不读 `IS`/`DB`；
2. 完成判定用 `cacheClean/invalidate` + `dsb`，超时用 `mach_absolute_time`；
3. 中断路径作为可选加速（`armcpu_spi_attach(109)`），失败也不影响轮询；
4. 之后 `probe=10` 的 GPT 读取、`probe=9` 的容量查询都能正常走完。

### 112.4 恢复到安卓的命令（本轮已交代）

```bash
fastboot flash vendor_boot_a "E:\\新建文件夹 (2)\\out\\vendor_boot.img"   # 原厂备份 0bf4a80a…
fastboot reboot
```
"""
text = status.read_text(encoding='utf-8')
if '## 112. 问题分析汇总' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 112')
else:
    print('already present')
PY
echo "STATUS_112_DONE"
