#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-123.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 123. 夜间自主推进：DMA 基址补全、寄存器审计、镜像预检（2026-12-12 10:10）

设备已恢复安卓并关机，以下工作在离线状态下完成。

### 123.1 DMA 基址修复补全

`native-ufs-dma-bias` 原来只减了**队列缓冲区**的基址；数据路径仍会拿到内核地址。现已统一：

| 路径 | 处理 |
|---|---|
| 队列缓冲区 `gHost.phys` | 分配时减基址（原有）|
| `hostContiguous()`（数据/列表缓冲）| 校验后减基址 |
| `hostDmaAddress()`（零拷贝）| 校验后减基址 |
| 全局 `gDmaBias` | 由 boot-arg 记录，供上述路径共用 |

### 123.2 UFSHCI 寄存器审计（脚本 `scripts/ufs-register-audit.py`）

对照规范逐项检查驱动用到的偏移，发现并修复了 **UTMRLBA/UTRLRSR 混淆的全部残留**：

| 位置 | 原 | 现 |
|---|---|---|
| `RootQueue.h` 停止/启动 | `0x60` | `0x5C`（UTRLRSR）|
| `adoptAndRead()` 停止/启动 | `0x60` | `0x5C` |
| `adoptAndRead()` 固件未完成检查 | `0x78`（不存在）| `0x68`（UTMRLDB）|
| 转储探针字段 | `0x14/0x18/0x1c/0x70/0x80/0x88` | `0x38/0x3C/0x40/0x44/0x48`、`0x60..0x6C` |

### 123.3 根镜像本地预检（脚本 `scripts/verify-userdata-image.py`）

用与 `RootLayout.h` 完全相同的规则离线校验 `userdata.img`：

```
manifest magic: 474e4853 544f4f52  (SHNGROOT)
version=1 entries=2 imageBytes=9382658048 (8.738 GiB)
manifest sha256: match
  [0] OS         window offset=0x100000    size=6077580800 (5.660 GiB)
  [1] SystemOS   window offset=0x16a600000 size=3303014400 (3.076 GiB)
=> image is consistent with RootLayout.h: OK
```

⇒ 只要 UTP 打通，`findRootLayout` 应能直接通过。

### 123.4 备好的镜像（同一内核 `37d0bced…` / 最新 `ea37adfc…`）

| 镜像 | 用途 |
|---|---|
| `C:\\cf\\vb-utrlrsr.img` | **主实验**：UTRLRSR 修复 + DMA 基址 + wait=3 |
| `C:\\cf\\vb-regdump.img` | 提交前全量寄存器转储 |
| `C:\\cf\\vb-reset.img` | 控制器复位后重试 |
| `C:\\cf\\vb-pwrsweep.img` | PA_PWRMODE 取值扫描 |

另有自动值守脚本 `scripts/watch-fastboot.ps1`：设备一进入 fastboot 就刷 `vb-utrlrsr.img` 并启动，
日志写在 `build-logs/watch-fastboot.log`（不干扰正常运行安卓的设备）。

### 123.5 下一步（设备可用时）

1. 看 `vb-utrlrsr` 结果：
   - 出现任何 `root check` / GPT 文案 ⇒ UTP 通了，进入根挂载；
   - 仍彩条 ⇒ 用 `vb-regdump` 取寄存器快照，再用 `vb-reset`、`vb-pwrsweep` 逐个排除。
2. UTP 通后若卡在清单/挂载，按 `findRootLayout` 的阶段名（GPT header → entries → manifest → windows）定位。
"""
if '## 123. 夜间自主推进' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 123 appended')
else:
    print('already present')
PY
grep -c '## 123' "$W/STATUS.md"
echo "STATUS_123_DONE"
