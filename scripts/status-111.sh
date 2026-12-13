#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-111.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
## 111. UTP 通道定性结论（2026-12-11 10:45）

### 111.1 今天排除掉的所有假设

| 假设 | 实验 | 结果 |
|---|---|---|
| 大块物理连续 DMA 分配阻塞 | `native-ufs-dma=1` | ✅ 解决（单槽可分配）|
| SMMU 流冲突 | 接管 stream 0x60 / 接管其 CB | ✅ 通过（读回校验全过）|
| 内核缓冲在 4 GiB 之上 | `native-ufs-low-dma=1` | ❌ 系统给不出 4 GiB 以下连续块；但 adopt 路径用的是固件区 `0xc22f1000`（4 GiB 以下）**同样卡死** |
| 队列状态被我们改坏 | `native-ufs-nostop=1`（不停 UTRL、不改 UTRLBA、不清 IS，只热插 UTRD + 门铃）| ❌ 同样卡死 |
| 带数据 DMA 的 PRDT/缓冲问题 | `adopt-break=2`：只发一条**无数据**的 QUERY 请求 | ❌ 同样卡死 |

### 111.2 真机已确认的事实

- UIC（寄存器通道，无链路事务）：**完全可用**——`DME_GET PA_PWRMODE` 返回 `0x02`（PWM G2），`DME_LINK_STARTUP` 返回 `a`（重复启动被拒，说明链路已起）；
- 控制器状态：`IS=0`、`HCS=0x10f`（含 bit8 UP）、`HCE=1`、`DB=0`、`UTRLBA` 按我们的设置生效；
- 一旦提交**任何** UTP 请求（NOP/SSU/QUERY，有数据无数据都一样），后续对控制器的 MMIO 读就不再返回（`pollUfsTransfer` 的 200 ms 超时形同虚设）。

### 111.3 判断

控制器在等器件响应时把总线挂住（typical: 器件处于不可服务状态，控制器保持未完成事务）。**不是软件流程能靠改参数绕过的**，需要器件侧被正确唤醒或链路重新训练。

### 111.4 下一步的可行方向（按验证成本）

1. **对比 ABL 留下的现场**：`native-ufs-probe=6` 会把固件请求列表内容 dump 出来（不发命令，纯读内存）——看 ABL 最后提交的 UTRD/OCS，可判断器件在移交时是否已经"不响应"。
2. **中断 + ISR 路径**：改为 `UTRCE` + GIC SPI 109 中断驱动，若 ISR 能进，说明控制器其实完成了、只是轮询读挂了（那就能绕过）。
3. **器件复位/重新上电序列**：写 GCC 的 UFS 复位、PHY 重新初始化、`DME_LINK_STARTUP`——但 `code=a` 表明链路已起，风险是越改越坏；需要 cliffs 的 GCC/PHY 手册值。
4. **换验证载体**：先用 `probe=6` 读固件列表确认控制器 MMIO 在无命令时稳定，再决定是否值得继续。
"""
text = status.read_text(encoding='utf-8')
if '## 111. UTP 通道定性结论' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 111')
else:
    print('already present')
PY
echo "STATUS_111_DONE"
