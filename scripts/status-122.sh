#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-122.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 122. 找到 UTP 挂死的真正原因：RootQueue.h 用错寄存器（2026-12-12 10:05）

**这是整条链上最关键的一个发现。**

`RootQueue.h` 的 `hostStartQueue()` / `hostStopQueue()` 把 **0x60** 当作"请求列表就绪"寄存器，
但按 UFSHCI 规范：

| 偏移 | 寄存器 | 用途 |
|---|---|---|
| 0x50 / 0x54 | UTRLBA / UTRLBAU | 请求列表基址 |
| 0x58 | UTRLDB | 门铃 |
| **0x5C** | **UTRLRSR** | **请求列表就绪状态（必须由软件置 1）** |
| 0x60 / 0x64 | **UTMRLBA / UTMRLBAU** | **任务管理列表基址** |
| 0x6C | UTMRLRSR | 任务管理列表就绪 |

后果（与真机现象完全吻合）：

1. `hostStartQueue()` 把 `1` 写进 **UTMRLBA**（破坏任务管理列表地址），再读回 0x60 判断"就绪" —— 永远通过；
2. **UTRLRSR 从未置 1**，控制器不认为请求列表就绪；
3. 于是第一次写 **UTRLDB(0x58)** 时寄存器接口直接卡死 —— 无中断、之后任何读都不返回；
4. 真机表现：彩条 + USB 失效。门铃探针（写完即 panic、不做任何读）证明**写操作本身**卡死。

### 修复

```c
// stop
hostWrite (0x24, 0);
hostWrite (0x5c, 0);                       // UTRLRSR = 0
if (!hostWaitRegister (0x5c, 1, 0)) { ... }

// start（写完 UTRLBA/UTRLBAU 之后）
hostWrite (0x20, gRootDiagnostic.isBefore);
hostWrite (0x5c, 1);                       // UTRLRSR = 1（原为 hostWrite (0x60, 1)）
if (!hostWaitRegister (0x5c, 1, 1) || !hostWaitRegister (0x30, 3, 3)) { ... }
```

### 构建产物

- 内核 `e1233c28fb8c0ad7…`（含 UTRLRSR 修复 + DMA 基址修复 + wait=3）
- 镜像 `out/vendor_boot-chenfeng-ipad-utrlrsr.img` = `4ae65cab58a6e242…`（已复制到 `C:\\cf\\vb-utrlrsr.img`）
- 启动参数：`root=1 dma=1 wait=3 dma-bias=34359738368`

### 同时修复的 DMA 地址 bug（§121 之后）

内核物理地址 = 硬件地址 + `dram_base(0x800000000)`。新增 `native-ufs-dma-bias`：

- 必须用**十进制** `34359738368`（`PE_parse_boot_argn` 不解析 64 位十六进制）
- 生效后控制器收到 `0x0CBEC9000`，与固件的 `0xC22F1000` 同区间

### 备好的其他实验（同一内核，boot-arg 切换）

| 参数 | 作用 |
|---|---|
| `native-ufs-regdump=1` | 提交前全量打印 CAP/VER/HCS/HCE/IS/UTRLBA/UTRLDB/UTRLRSR/UTMRLBA… |
| `native-ufs-reset=1` | HCE 关闭 → HCS.UFSHCR 复位 → 等待清零 → 重新使能 |
| `native-ufs-pwr-sweep=1` | 扫描 PA_PWRMODE 取值 1..7/0x10..0x12，找器件接受的值 |
| `native-ufs-doorbell=1` | 写门铃后不读任何寄存器直接 panic（已用于定位）|
| `native-ufs-dma-bias=<十进制>` | 减 DRAM 基址 |

上游报告草稿：[ISSUE-UPSTREAM.md](ISSUE-UPSTREAM.md)。
"""
if '## 122. 找到 UTP 挂死的真正原因' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 122 appended')
else:
    print('already present')
PY
grep -c '## 122' "$W/STATUS.md"
echo "STATUS_122_DONE"
