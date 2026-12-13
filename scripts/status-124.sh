#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-124.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 124. 更正 §122：UTRLRSR 是 0x60，不是 0x5C（2026-12-12 10:10）

§122 的结论**是错的**，必须更正。

查证 Linux `include/ufs/ufshci.h`、FreeBSD、edk2、QEMU aspeed 多份实现，UFSHCI 的偏移是：

| 偏移 | 寄存器 |
|---|---|
| 0x50 / 0x54 | UTRLBA / UTRLBAU |
| **0x58** | **UTRLDBR（门铃）** |
| 0x5C | UTRLCLR（列表清除）|
| **0x60** | **UTRLRSR（运行/停止）← 上游用的就是这个，正确** |
| 0x70 / 0x74 | UTMRLBA / UTMRLBAU |
| **0x78** | **UTMRLDBR（任务管理门铃）** |
| 0x80 | UTMRLRSR |
| 0x90–0x9C | UICCMD / UICARG1..3 |

所以 `RootQueue.h` 里 `hostWrite(0x60, 1)` 是**正确的**，我先前把它改成 `0x5C` 反而破坏了列表启动
（0x5C 是 UTRLCLR）。已全部回滚：

- `RootQueue.h`：恢复 `0x60`（停止写 0、启动写 1 并轮询读回）
- `adoptAndRead()`：恢复 `0x60`，固件门铃检查恢复 `0x78`（UTMRLDBR）
- 转储探针：`utrlrsr=0x60`、`utmrlba=0x70..0x80`

### 124.1 仍然成立的真实修复

| 修复 | 状态 |
|---|---|
| DMA 基址 `native-ufs-dma-bias`（队列 + 数据 + 零拷贝）| ✅ 保留，实测生效（`segment=cb…` vs `vtophys=8cb…`）|
| `native-ufs-dma` 早期启动小布局 | ✅ |
| SMMU `ownBank` 接管 | ✅ 实测通过 |
| compatible/provider 本机适配 | ✅ |

### 124.2 待验证的组合

`vb-bias2`（基址修复 + 上游 0x60）曾彩条，说明**基址修复本身不足**；现在寄存器已回滚到正确状态，
重新构建的镜像（内核 `47fc72a3…`）与备选探针已就绪：

| 镜像 | 内容 |
|---|---|
| `C:\\cf\\vb-utrlrsr.img` | 主实验（基址 + 正确 0x60 + wait=3）|
| `C:\\cf\\vb-regdump.img` | 提交前全量寄存器 |
| `C:\\cf\\vb-reset.img` | 控制器复位重试 |
| `C:\\cf\\vb-pwrsweep.img` | PA_PWRMODE 扫描 |

### 124.3 教训

寄存器级改动必须先对照规范/多份实现交叉验证，再上真机；本次错误的代价是一次构建与一次真机结论。
"""
if '## 124. 更正 §122' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 124 appended')
else:
    print('already present')
PY
grep -c '## 124' "$W/STATUS.md"
echo "STATUS_124_DONE"
